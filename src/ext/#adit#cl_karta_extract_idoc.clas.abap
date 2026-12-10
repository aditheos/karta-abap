"! <p class="shorttext synchronized">Karta: IDocs in error (classic ABAP: EDIDC/EDIDS)</p>
"! Finds IDocs whose current status is one of the statuses the customer opted in to in
"! /ADIT/KIDOCF. Nothing is sent until there is at least one Include rule.
"! Rules: direction, message type, partner type and partner may be '*'; the status must
"! be given (e.g. 51). The partner is the one on the other side: the sender of an inbound
"! IDoc, the receiver of an outbound one. An Exclude rule that matches always wins.
"! Only IDocs still in error after MIN_AGE minutes are sent, so the customer's own retry
"! jobs (RBDMANI2) get their chance first.
"! Classic ABAP: reads EDIDC/EDIDS, which are not released for ABAP Cloud (on-prem/PCE only).
CLASS /adit/cl_karta_extract_idoc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /adit/if_karta_extractor.

    CONSTANTS c_source_type TYPE /adit/k_source_type VALUE 'IDOC'.
    CONSTANTS c_default_lookback TYPE i VALUE 7.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_idoc,
        docnum TYPE edidc-docnum,
        status TYPE edidc-status,
        direct TYPE edidc-direct,
        mestyp TYPE edidc-mestyp,
        idoctp TYPE edidc-idoctp,
        cimtyp TYPE edidc-cimtyp,
        sndprt TYPE edidc-sndprt,
        sndprn TYPE edidc-sndprn,
        rcvprt TYPE edidc-rcvprt,
        rcvprn TYPE edidc-rcvprn,
        credat TYPE edidc-credat,
        cretim TYPE edidc-cretim,
        upddat TYPE edidc-upddat,
        updtim TYPE edidc-updtim,
      END OF ty_idoc,
      tt_idoc TYPE STANDARD TABLE OF ty_idoc WITH EMPTY KEY,

      BEGIN OF ty_status,
        docnum TYPE edids-docnum,
        countr TYPE edids-countr,
        status TYPE edids-status,
        statxt TYPE edids-statxt,
        stamid TYPE edids-stamid,
        stamno TYPE edids-stamno,
        stapa1 TYPE edids-stapa1,
        stapa2 TYPE edids-stapa2,
        stapa3 TYPE edids-stapa3,
        stapa4 TYPE edids-stapa4,
        logdat TYPE edids-logdat,
        logtim TYPE edids-logtim,
      END OF ty_status,
      tt_status TYPE STANDARD TABLE OF ty_status WITH EMPTY KEY,

      "! Raw source data sent to Karta (field names become lower case in JSON)
      BEGIN OF ty_payload,
        edidc        TYPE ty_idoc,
        edids        TYPE ty_status,
        message_text TYPE string,
        process_area TYPE /adit/k_process_area,
      END OF ty_payload,

      "! Signals that separate DATA / CONFIG / TEMPORARY causes (ADR-009)
      BEGIN OF ty_evidence,
        message_namespace TYPE string,
        message_number    TYPE string,
        same_error_count  TYPE i,
        retry_attempts    TYPE i,
      END OF ty_evidence,

      tt_filter TYPE STANDARD TABLE OF /adit/kidocf WITH EMPTY KEY.

    METHODS is_relevant
      IMPORTING is_idoc      TYPE ty_idoc
                it_filter    TYPE tt_filter
      RETURNING VALUE(rv_ok) TYPE abap_bool.

    METHODS rule_matches
      IMPORTING is_idoc      TYPE ty_idoc
                is_rule      TYPE /adit/kidocf
      RETURNING VALUE(rv_ok) TYPE abap_bool.

    METHODS message_text
      IMPORTING is_status      TYPE ty_status
      RETURNING VALUE(rv_text) TYPE string.

    "! Karta needs a module; its classifier re-assesses it anyway
    METHODS module_for_area
      IMPORTING iv_area          TYPE /adit/k_process_area
      RETURNING VALUE(rv_module) TYPE string.

    "! EDIDS log date/time are system local time; Karta wants UTC
    METHODS occurred_at
      IMPORTING is_status     TYPE ty_status
      RETURNING VALUE(rv_iso) TYPE string.
ENDCLASS.


CLASS /adit/cl_karta_extract_idoc IMPLEMENTATION.

  METHOD /adit/if_karta_extractor~extract.
    DATA lr_status TYPE RANGE OF edi_status.

    " Opt-in: without an Include rule nothing leaves SAP
    SELECT * FROM /adit/kidocf INTO TABLE @DATA(lt_filter).
    LOOP AT lt_filter INTO DATA(ls_rule) WHERE incl_excl = 'I' AND status <> '*'.
      IF NOT line_exists( lr_status[ low = ls_rule-status ] ).
        APPEND VALUE #( sign = 'I' option = 'EQ' low = ls_rule-status ) TO lr_status.
      ENDIF.
    ENDLOOP.
    IF lr_status IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lv_days) = COND i( WHEN is_settings-lookback_days > 0 THEN is_settings-lookback_days
                                                             ELSE c_default_lookback ).
    DATA(lv_since) = CONV d( sy-datum - lv_days ).

    DATA lt_idoc TYPE tt_idoc.
    SELECT docnum, status, direct, mestyp, idoctp, cimtyp, sndprt, sndprn, rcvprt, rcvprn,
           credat, cretim, upddat, updtim
      FROM edidc
      WHERE credat >= @lv_since
        AND status IN @lr_status
      ORDER BY docnum
      INTO CORRESPONDING FIELDS OF TABLE @lt_idoc.

    " Relevant per the rules, and still in error after the minimum age
    LOOP AT lt_idoc INTO DATA(ls_idoc).
      DATA(lv_age_minutes) = ( ( sy-datum - ls_idoc-upddat ) * 86400
                               + ( sy-uzeit - ls_idoc-updtim ) ) / 60.
      IF lv_age_minutes < is_settings-min_age
         OR is_relevant( is_idoc = ls_idoc it_filter = lt_filter ) = abap_false.
        DELETE lt_idoc.
      ENDIF.
    ENDLOOP.
    IF lt_idoc IS INITIAL.
      RETURN.
    ENDIF.

    DATA lt_status TYPE tt_status.
    SELECT docnum, countr, status, statxt, stamid, stamno, stapa1, stapa2, stapa3, stapa4,
           logdat, logtim
      FROM edids
      FOR ALL ENTRIES IN @lt_idoc
      WHERE docnum = @lt_idoc-docnum
      INTO CORRESPONDING FIELDS OF TABLE @lt_status.
    SORT lt_status BY docnum ASCENDING countr DESCENDING.

    " The latest status record of each IDoc (the error being reported)
    DATA lt_last TYPE tt_status.
    LOOP AT lt_idoc INTO ls_idoc.
      READ TABLE lt_status INTO DATA(ls_last) WITH KEY docnum = ls_idoc-docnum
                                                       status = ls_idoc-status.
      IF sy-subrc = 0.
        APPEND ls_last TO lt_last.
      ENDIF.
    ENDLOOP.

    DATA(lo_area) = NEW /adit/cl_karta_process_area( ).
    LOOP AT lt_idoc INTO ls_idoc.
      ls_last = VALUE #( lt_last[ docnum = ls_idoc-docnum ] OPTIONAL ).
      IF ls_last IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(ls_evidence) = VALUE ty_evidence(
        message_namespace = condense( CONV string( ls_last-stamid ) )
        message_number    = condense( CONV string( ls_last-stamno ) )
        " other IDocs failing with the same message: many = likely CONFIG
        same_error_count  = REDUCE i( INIT n = 0
                                      FOR ls_other IN lt_last
                                      WHERE ( stamid = ls_last-stamid AND stamno = ls_last-stamno
                                              AND docnum <> ls_last-docnum )
                                      NEXT n = n + 1 )
        " earlier failures of this IDoc with the same status (after reprocessing)
        retry_attempts    = REDUCE i( INIT n = 0
                                      FOR ls_hist IN lt_status
                                      WHERE ( docnum = ls_idoc-docnum AND status = ls_idoc-status
                                              AND countr <> ls_last-countr )
                                      NEXT n = n + 1 ) ).

      DATA(lv_area) = lo_area->derive( iv_source_type = c_source_type
                                       iv_object_type = 'EDIDC'
                                       iv_object_key  = CONV #( ls_idoc-docnum ) ).
      DATA(lv_text) = message_text( ls_last ).
      " ALPHA = OUT keeps the field length; condense drops the padding blanks
      DATA(lv_docnum_out) = condense( |{ ls_idoc-docnum ALPHA = OUT }| ).
      DATA(lv_countr_out) = condense( |{ ls_last-countr ALPHA = OUT }| ).

      APPEND VALUE #(
        external_ref  = |IDOC-{ lv_docnum_out }-{ lv_countr_out }|
        source_type   = c_source_type
        module        = module_for_area( lv_area )
        severity      = `MEDIUM`
        object_type   = `EDIDC`
        object_key    = CONV string( ls_idoc-docnum )
        error_code    = COND #( WHEN ls_last-stamid IS NOT INITIAL
                                THEN condense( |{ ls_last-stamid }/{ ls_last-stamno }| )
                                ELSE |STATUS_{ ls_idoc-status }| )
        error_message = COND #( WHEN lv_text IS NOT INITIAL THEN lv_text
                                ELSE |IDoc { lv_docnum_out } in status { ls_idoc-status }| )
        occurred_at   = occurred_at( ls_last )
        payload       = NEW ty_payload( edidc        = ls_idoc
                                        edids        = ls_last
                                        message_text = lv_text
                                        process_area = lv_area )
        evidence      = NEW ty_evidence( ls_evidence ) )
        TO rt_exceptions.
    ENDLOOP.
  ENDMETHOD.


  METHOD is_relevant.
    LOOP AT it_filter INTO DATA(ls_rule) WHERE incl_excl = 'E'.
      IF rule_matches( is_idoc = is_idoc is_rule = ls_rule ) = abap_true.
        RETURN.  " exclude wins
      ENDIF.
    ENDLOOP.
    LOOP AT it_filter INTO ls_rule WHERE incl_excl = 'I'.
      IF rule_matches( is_idoc = is_idoc is_rule = ls_rule ) = abap_true.
        rv_ok = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD rule_matches.
    " The partner on the other side: sender of an inbound IDoc, receiver of an outbound one
    DATA(lv_partner_type) = COND edi_sndprt( WHEN is_idoc-direct = '2' THEN is_idoc-sndprt
                                                                     ELSE is_idoc-rcvprt ).
    DATA(lv_partner) = COND edi_sndprn( WHEN is_idoc-direct = '2' THEN is_idoc-sndprn
                                                                ELSE is_idoc-rcvprn ).
    rv_ok = xsdbool( ( is_rule-direct       = '*' OR is_rule-direct       = is_idoc-direct )
                 AND ( is_rule-mestyp       = '*' OR is_rule-mestyp       = is_idoc-mestyp )
                 AND ( is_rule-partner_type = '*' OR is_rule-partner_type = lv_partner_type )
                 AND ( is_rule-partner      = '*' OR is_rule-partner      = lv_partner )
                 AND ( is_rule-status       = '*' OR is_rule-status       = is_idoc-status ) ).
  ENDMETHOD.


  METHOD message_text.
    " The text BD87 shows: the T100 message with its variables, else the stored status text
    IF is_status-stamid IS NOT INITIAL.
      MESSAGE ID is_status-stamid TYPE 'E' NUMBER is_status-stamno
        WITH is_status-stapa1 is_status-stapa2 is_status-stapa3 is_status-stapa4
        INTO rv_text.
    ELSE.
      rv_text = is_status-statxt.
      REPLACE FIRST OCCURRENCE OF '&' IN rv_text WITH is_status-stapa1.
      REPLACE FIRST OCCURRENCE OF '&' IN rv_text WITH is_status-stapa2.
      REPLACE FIRST OCCURRENCE OF '&' IN rv_text WITH is_status-stapa3.
      REPLACE FIRST OCCURRENCE OF '&' IN rv_text WITH is_status-stapa4.
    ENDIF.
    rv_text = condense( rv_text ).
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
    CONVERT DATE is_status-logdat TIME is_status-logtim INTO TIME STAMP lv_ts TIME ZONE lv_zone.
    IF sy-subrc <= 4 AND lv_ts IS NOT INITIAL.
      rv_iso = /adit/cl_karta_client=>to_iso_timestamp( CONV #( lv_ts ) ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
