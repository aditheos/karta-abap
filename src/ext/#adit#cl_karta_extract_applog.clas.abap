"! <p class="shorttext synchronized">Karta: application logs in error (classic BAL)</p>
"! Finds application logs (SLG1) with error or abort messages whose object, subobject and
"! external ID the customer opted in to in /ADIT/KBALF. Nothing is sent until there is at
"! least one Include rule.
"! Rules: object, subobject and external ID may be '*' (subobject and external ID also
"! blank) for any; the external ID may be a pattern such as 'ZINV*'. An Exclude rule
"! that matches always wins.
"! One exception per log: the first abort message, else the first error message, is the
"! error reported; up to 20 error and abort messages go along in the payload.
"! Only logs older than MIN_AGE minutes are sent, so a running job can finish its log.
"! Classic ABAP: reads BALHDR and uses the BAL_* function modules (on-prem/PCE only).
CLASS /adit/cl_karta_extract_applog DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /adit/if_karta_extractor.

    CONSTANTS c_source_type TYPE /adit/k_source_type VALUE 'APPLICATION_LOG'.
    CONSTANTS c_default_lookback TYPE i VALUE 7.
    CONSTANTS c_default_max TYPE i VALUE 100.
    CONSTANTS c_max_messages TYPE i VALUE 20.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_header,
        lognumber  TYPE balhdr-lognumber,
        object     TYPE balhdr-object,
        subobject  TYPE balhdr-subobject,
        extnumber  TYPE balhdr-extnumber,
        aldate     TYPE balhdr-aldate,
        altime     TYPE balhdr-altime,
        aluser     TYPE balhdr-aluser,
        altcode    TYPE balhdr-altcode,
        alprog     TYPE balhdr-alprog,
        msg_cnt_a  TYPE balhdr-msg_cnt_a,
        msg_cnt_e  TYPE balhdr-msg_cnt_e,
        msg_cnt_al TYPE balhdr-msg_cnt_al,
        log_handle TYPE balhdr-log_handle,
      END OF ty_header,
      tt_header TYPE STANDARD TABLE OF ty_header WITH EMPTY KEY,

      BEGIN OF ty_message,
        msgty TYPE symsgty,
        msgid TYPE symsgid,
        msgno TYPE symsgno,
        text  TYPE string,
      END OF ty_message,
      tt_message TYPE STANDARD TABLE OF ty_message WITH EMPTY KEY,

      BEGIN OF ty_log,
        header      TYPE ty_header,
        main        TYPE ty_message,
        messages    TYPE tt_message,
        error_count TYPE i,
      END OF ty_log,
      tt_log TYPE STANDARD TABLE OF ty_log WITH EMPTY KEY,

      " Raw source data sent to Karta (field names become lower case in JSON)
      BEGIN OF ty_payload,
        balhdr       TYPE ty_header,
        messages     TYPE tt_message,
        process_area TYPE /adit/k_process_area,
      END OF ty_payload,

      " Signals that separate DATA / CONFIG / TEMPORARY causes (ADR-009).
      " Counts of 0 are dropped by the JSON converter; Karta fills them in as 0.
      BEGIN OF ty_evidence,
        message_namespace          TYPE string,
        message_number             TYPE string,
        same_error_count           TYPE i,
        other_failed_runs_same_job TYPE i,
        error_messages_in_log      TYPE i,
      END OF ty_evidence,

      tt_filter TYPE STANDARD TABLE OF /adit/kbalf WITH EMPTY KEY.

    METHODS is_relevant
      IMPORTING is_header    TYPE ty_header
                it_filter    TYPE tt_filter
      RETURNING VALUE(rv_ok) TYPE abap_bool.

    METHODS rule_matches
      IMPORTING is_header    TYPE ty_header
                is_rule      TYPE /adit/kbalf
      RETURNING VALUE(rv_ok) TYPE abap_bool.

    "! Loads the logs and keeps their error and abort messages
    METHODS read_messages
      IMPORTING it_header     TYPE tt_header
      RETURNING VALUE(rt_log) TYPE tt_log.

    METHODS external_ref
      IMPORTING iv_lognumber  TYPE balognr
      RETURNING VALUE(rv_ref) TYPE /adit/kpush-external_ref.

    "! Karta needs a module; its classifier re-assesses it anyway
    METHODS module_for_area
      IMPORTING iv_area          TYPE /adit/k_process_area
      RETURNING VALUE(rv_module) TYPE string.

    "! Log date/time are system local time; Karta wants UTC
    METHODS occurred_at
      IMPORTING iv_date       TYPE d
                iv_time       TYPE t
      RETURNING VALUE(rv_iso) TYPE string.
ENDCLASS.


CLASS /adit/cl_karta_extract_applog IMPLEMENTATION.

  METHOD /adit/if_karta_extractor~extract.
    DATA lt_filter TYPE tt_filter.
    DATA lr_object TYPE RANGE OF balobj_d.

    " Opt-in: without an Include rule nothing leaves SAP
    SELECT * FROM /adit/kbalf INTO TABLE @lt_filter.
    IF NOT line_exists( lt_filter[ incl_excl = 'I' ] ).
      RETURN.
    ENDIF.
    " Read only the included log objects, unless a rule includes all ('*')
    IF NOT line_exists( lt_filter[ incl_excl = 'I' object = '*' ] ).
      LOOP AT lt_filter INTO DATA(ls_rule) WHERE incl_excl = 'I'.
        IF NOT line_exists( lr_object[ low = ls_rule-object ] ).
          APPEND VALUE #( sign = 'I' option = 'EQ' low = ls_rule-object ) TO lr_object.
        ENDIF.
      ENDLOOP.
    ENDIF.

    DATA(lv_days) = COND i( WHEN is_settings-lookback_days > 0 THEN is_settings-lookback_days
                                                             ELSE c_default_lookback ).
    DATA(lv_since) = CONV d( sy-datum - lv_days ).

    " Logs with at least one error or abort message, newest first
    DATA lt_header TYPE tt_header.
    SELECT lognumber, object, subobject, extnumber, aldate, altime, aluser, altcode, alprog,
           msg_cnt_a, msg_cnt_e, msg_cnt_al, log_handle
      FROM balhdr
      WHERE aldate >= @lv_since
        AND object IN @lr_object
        AND ( msg_cnt_a > 0 OR msg_cnt_e > 0 )
      ORDER BY aldate DESCENDING, altime DESCENDING, lognumber DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @lt_header.

    LOOP AT lt_header INTO DATA(ls_header).
      IF is_relevant( is_header = ls_header it_filter = lt_filter ) = abap_false.
        DELETE lt_header.
      ENDIF.
    ENDLOOP.
    IF lt_header IS INITIAL.
      RETURN.
    ENDIF.

    " Skip logs already sent before loading messages, so they don't use up the cap
    DATA lt_sent TYPE SORTED TABLE OF /adit/kpush-external_ref WITH UNIQUE KEY table_line.
    SELECT external_ref FROM /adit/kpush
      WHERE source_type = @c_source_type
      INTO TABLE @lt_sent.

    DATA(lv_max) = COND i( WHEN is_settings-max_per_run > 0 THEN is_settings-max_per_run
                                                           ELSE c_default_max ).
    DATA lt_candidate TYPE tt_header.
    LOOP AT lt_header INTO ls_header.
      DATA(lv_age_minutes) = ( ( sy-datum - ls_header-aldate ) * 86400
                               + ( sy-uzeit - ls_header-altime ) ) / 60.
      IF lv_age_minutes < is_settings-min_age
         OR line_exists( lt_sent[ table_line = external_ref( ls_header-lognumber ) ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_header TO lt_candidate.
      IF lines( lt_candidate ) >= lv_max.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lt_candidate IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_log) = read_messages( lt_candidate ).

    DATA(lo_area) = NEW /adit/cl_karta_process_area( ).
    LOOP AT lt_log INTO DATA(ls_log).
      DATA(ls_evidence) = VALUE ty_evidence(
        message_namespace     = condense( CONV string( ls_log-main-msgid ) )
        message_number        = condense( CONV string( ls_log-main-msgno ) )
        " other logs in this run failing with the same message: many = likely CONFIG
        same_error_count      = REDUCE i( INIT n = 0
                                          FOR ls_other IN lt_log
                                          WHERE ( main-msgid = ls_log-main-msgid
                                                  AND main-msgno = ls_log-main-msgno
                                                  AND header-lognumber <> ls_log-header-lognumber )
                                          NEXT n = n + 1 )
        " other failed runs of the same job (object/subobject) in the look-back,
        " whatever their error: a job that fails often
        other_failed_runs_same_job = REDUCE i( INIT n = 0
                                               FOR ls_prev IN lt_header
                                               WHERE ( object = ls_log-header-object
                                                       AND subobject = ls_log-header-subobject
                                                       AND lognumber <> ls_log-header-lognumber )
                                               NEXT n = n + 1 )
        error_messages_in_log = ls_log-error_count ).

      DATA(lv_area) = lo_area->derive( iv_source_type = c_source_type
                                       iv_object_type = 'BALHDR'
                                       iv_object_key  = CONV #( ls_log-header-lognumber ) ).
      DATA(lv_lognumber_out) = condense( |{ ls_log-header-lognumber ALPHA = OUT }| ).

      APPEND VALUE #(
        external_ref  = external_ref( ls_log-header-lognumber )
        source_type   = c_source_type
        module        = module_for_area( lv_area )
        severity      = COND #( WHEN ls_log-header-msg_cnt_a > 0 THEN `HIGH` ELSE `MEDIUM` )
        object_type   = `BALHDR`
        object_key    = lv_lognumber_out
        error_code    = COND #( WHEN ls_log-main-msgid IS NOT INITIAL
                                THEN condense( |{ ls_log-main-msgid }/{ ls_log-main-msgno }| )
                                ELSE condense( CONV string( ls_log-header-object ) ) )
        error_message = COND #( WHEN ls_log-main-text IS NOT INITIAL THEN ls_log-main-text
                                ELSE |Application log { lv_lognumber_out } ({ ls_log-header-object }) has errors| )
        occurred_at   = occurred_at( iv_date = ls_log-header-aldate iv_time = ls_log-header-altime )
        payload       = NEW ty_payload( balhdr       = ls_log-header
                                        messages     = ls_log-messages
                                        process_area = lv_area )
        evidence      = NEW ty_evidence( ls_evidence ) )
        TO rt_exceptions.
    ENDLOOP.
  ENDMETHOD.


  METHOD is_relevant.
    LOOP AT it_filter INTO DATA(ls_rule) WHERE incl_excl = 'E'.
      IF rule_matches( is_header = is_header is_rule = ls_rule ) = abap_true.
        RETURN.  " exclude wins
      ENDIF.
    ENDLOOP.
    LOOP AT it_filter INTO ls_rule WHERE incl_excl = 'I'.
      IF rule_matches( is_header = is_header is_rule = ls_rule ) = abap_true.
        rv_ok = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD rule_matches.
    rv_ok = xsdbool( ( is_rule-object = '*' OR is_rule-object = is_header-object )
                 AND ( is_rule-subobject = '*' OR is_rule-subobject IS INITIAL
                       OR is_rule-subobject = is_header-subobject )
                 AND ( is_rule-extnumber = '*' OR is_rule-extnumber IS INITIAL
                       OR is_header-extnumber CP is_rule-extnumber ) ).
  ENDMETHOD.


  METHOD read_messages.
    DATA lt_lognumber  TYPE bal_t_logn.
    DATA lt_log_handle TYPE bal_t_logh.
    DATA lt_msg_handle TYPE bal_t_msgh.
    DATA ls_msg        TYPE bal_s_msg.
    DATA lv_text       TYPE c LENGTH 255.

    lt_lognumber = VALUE #( FOR ls_h IN it_header ( ls_h-lognumber ) ).
    CALL FUNCTION 'BAL_DB_LOAD'
      EXPORTING
        i_t_lognumber     = lt_lognumber
      IMPORTING
        e_t_log_handle    = lt_log_handle
        e_t_msg_handle    = lt_msg_handle
      EXCEPTIONS
        no_logs_specified = 1
        log_not_found     = 2
        OTHERS            = 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    rt_log = VALUE #( FOR ls_hdr IN it_header ( header = ls_hdr ) ).
    LOOP AT lt_msg_handle INTO DATA(ls_handle).
      ASSIGN rt_log[ header-log_handle = ls_handle-log_handle ] TO FIELD-SYMBOL(<ls_log>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      CLEAR: ls_msg, lv_text.
      CALL FUNCTION 'BAL_LOG_MSG_READ'
        EXPORTING
          i_s_msg_handle = ls_handle
        IMPORTING
          e_s_msg        = ls_msg
          e_txt_msg      = lv_text
        EXCEPTIONS
          log_not_found  = 1
          msg_not_found  = 2
          OTHERS         = 3.
      IF sy-subrc <> 0 OR ( ls_msg-msgty <> 'A' AND ls_msg-msgty <> 'E' ).
        CONTINUE.
      ENDIF.

      <ls_log>-error_count += 1.
      DATA(ls_message) = VALUE ty_message( msgty = ls_msg-msgty
                                           msgid = ls_msg-msgid
                                           msgno = ls_msg-msgno
                                           text  = condense( CONV string( lv_text ) ) ).
      IF lines( <ls_log>-messages ) < c_max_messages.
        APPEND ls_message TO <ls_log>-messages.
      ENDIF.
      " The first abort, else the first error, is the error reported
      IF <ls_log>-main IS INITIAL OR ( ls_message-msgty = 'A' AND <ls_log>-main-msgty <> 'A' ).
        <ls_log>-main = ls_message.
      ENDIF.
    ENDLOOP.

    " Free only the logs loaded here; the caller may hold logs of its own
    CALL FUNCTION 'BAL_GLB_MEMORY_REFRESH'
      EXPORTING
        i_refresh_all            = space
        i_t_logs_to_be_refreshed = lt_log_handle
      EXCEPTIONS
        OTHERS                   = 1.

    DELETE rt_log WHERE main IS INITIAL.
  ENDMETHOD.


  METHOD external_ref.
    DATA(lv_number) = condense( |{ iv_lognumber ALPHA = OUT }| ).
    rv_ref = |BAL-{ lv_number }|.
  ENDMETHOD.


  METHOD module_for_area.
    rv_module = SWITCH #( iv_area
                          WHEN 'SALES'   THEN `SD`
                          WHEN 'FINANCE' THEN `FI`
                          WHEN 'ASSET'   THEN `PM`
                          ELSE                `MM` ).
  ENDMETHOD.


  METHOD occurred_at.
    DATA lv_ts TYPE timestamp.
    SELECT SINGLE tzonesys FROM ttzcu INTO @DATA(lv_zone).
    IF lv_zone IS INITIAL.
      lv_zone = sy-zonlo.
    ENDIF.
    CONVERT DATE iv_date TIME iv_time INTO TIME STAMP lv_ts TIME ZONE lv_zone.
    IF sy-subrc <= 4 AND lv_ts IS NOT INITIAL.
      rv_iso = /adit/cl_karta_client=>to_iso_timestamp( CONV #( lv_ts ) ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
