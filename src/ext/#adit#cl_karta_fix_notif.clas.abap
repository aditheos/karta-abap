"! <p class="shorttext synchronized">Karta: create a PM notification (classic BAPIs)</p>
"! PM_CREATE_NOTIFICATION on S/4HANA 2023: I_MaintenanceNotificationTP_3 doesn't exist there
"! and I_MaintenanceNotificationTP_2 can't set the long text, so the notification is created
"! with SAP's classic notification BAPIs (BAPI_ALM_NOTIF_CREATE / _SAVE), like IW21.
"! Header text, long text with Karta's diagnosis, and one item with the damage code from
"! /ADIT/KDMG. SAP's own notification authorisation applies to the person who clicked Run.
"! Classic ABAP: on-prem/PCE only.
CLASS /adit/cl_karta_fix_notif DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /adit/if_karta_fix.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_notif_params,
        asset       TYPE string,
        damage_code TYPE string,
        description TYPE string,
      END OF ty_notif_params.
ENDCLASS.


CLASS /adit/cl_karta_fix_notif IMPLEMENTATION.

  METHOD /adit/if_karta_fix~execute.
    DATA ls_params    TYPE ty_notif_params.
    DATA lv_equnr     TYPE equnr.
    DATA lv_techobj   TYPE string.
    DATA lv_techobj_int TYPE string.
    DATA lv_objtype   TYPE c LENGTH 10.
    DATA lv_text      TYPE c LENGTH 40.
    DATA lv_long      TYPE string.
    DATA lv_also_open TYPE string.
    DATA ls_header    TYPE bapi2080_nothdri.
    DATA ls_created   TYPE bapi2080_nothdre.
    DATA ls_saved     TYPE bapi2080_nothdre.
    DATA lt_item      TYPE STANDARD TABLE OF bapi2080_notitemi WITH DEFAULT KEY.
    DATA lt_longtext  TYPE STANDARD TABLE OF bapi2080_notfulltxti WITH DEFAULT KEY.
    DATA lt_return    TYPE STANDARD TABLE OF bapiret2 WITH DEFAULT KEY.
    DATA lt_item      TYPE STANDARD TABLE OF bapi2080_notitemi WITH DEFAULT KEY.
    DATA lt_longtext  TYPE STANDARD TABLE OF bapi2080_notfulltxti WITH DEFAULT KEY.
    DATA lt_return    TYPE STANDARD TABLE OF bapiret2 WITH DEFAULT KEY.

    IF is_rec-fix_params IS NOT INITIAL.
      /ui2/cl_json=>deserialize( EXPORTING json = is_rec-fix_params
                                 CHANGING  data = ls_params ).
    ENDIF.
    IF ls_params-asset IS INITIAL.
      rs_result-message = |Fix { is_rec-fix_id } has no asset|.
      RETURN.
    ENDIF.

    " A number is an equipment, anything else a functional location
    IF condense( ls_params-asset ) CO '0123456789'.
      lv_equnr = |{ condense( ls_params-asset ) ALPHA = IN }|.
      lv_techobj = lv_equnr.
      lv_objtype = 'EAMS_EQUI'.
      " ALPHA = IN pads a string only when the width is given
      lv_techobj_int = |{ condense( ls_params-asset ) ALPHA = IN WIDTH = 18 }|.
    ELSE.
      lv_techobj = to_upper( condense( ls_params-asset ) ).
      lv_techobj_int = lv_techobj.
      lv_objtype = 'EAMS_FL'.
    ENDIF.

    SELECT SINGLE notif_type FROM /adit/kcfg WHERE cfg_id = 'DEFAULT' INTO @DATA(lv_type).
    IF lv_type IS INITIAL.
      lv_type = 'M1'.
    ENDIF.

    " SAP allows several open notifications on one object, and the open one may be about
    " something else: always create, and name the open ones so the planner can compare.
    " Privileged: the view silently drops notifications the user isn't fully authorised for.
    " Only the numbers are shown; opening one still needs the user's own authorisation.
    SELECT MaintenanceNotification FROM i_maintenancenotificationtp_2
      WITH PRIVILEGED ACCESS
      WHERE TechnicalObject IN ( @lv_techobj, @lv_techobj_int )
        AND NotificationType = @lv_type
        AND NotifProcessingPhase < '4'
      ORDER BY MaintenanceNotification DESCENDING
      INTO TABLE @DATA(lt_open)
      UP TO 6 ROWS.
    LOOP AT lt_open INTO DATA(ls_open).
      IF sy-tabix > 5.
        lv_also_open = |{ lv_also_open } and more|.
        EXIT.
      ENDIF.
      DATA(lv_open_no) = condense( |{ ls_open-MaintenanceNotification ALPHA = OUT }| ).
      lv_also_open = COND #( WHEN lv_also_open IS INITIAL THEN lv_open_no
                             ELSE |{ lv_also_open }, { lv_open_no }| ).
    ENDLOOP.

    " Short text holds 40 characters; the full description goes to the long text,
    " with the diagnosis so the planner sees why the notification exists
    DATA(lv_description) = COND string( WHEN ls_params-description IS NOT INITIAL THEN ls_params-description
                                        ELSE is_rec-fix_descr ).
    lv_text = lv_description.
    lv_long = lv_description.
    IF is_rec-root_cause IS NOT INITIAL.
      " Texts, not codes, in the user's language; the code only if no text exists
      SELECT SINGLE RootCauseClassText FROM /adit/i_karta_causetext
        WHERE RootCauseClass = @is_rec-root_cause_class AND Language = @sy-langu
        INTO @DATA(lv_cause_text).
      SELECT SINGLE ConfidenceText FROM /adit/i_karta_conftext
        WHERE Confidence = @is_rec-confidence AND Language = @sy-langu
        INTO @DATA(lv_conf_text).
      DATA(lv_cause) = COND string( WHEN lv_cause_text IS NOT INITIAL THEN lv_cause_text
                                    ELSE is_rec-root_cause_class ).
      DATA(lv_conf)  = COND string( WHEN lv_conf_text IS NOT INITIAL THEN lv_conf_text
                                    ELSE is_rec-confidence ).
      lv_long = |{ lv_long }{ cl_abap_char_utilities=>newline }{ cl_abap_char_utilities=>newline }| &&
                |Diagnosis (cause: { lv_cause }, confidence: { lv_conf }): { is_rec-root_cause }|.
    ENDIF.
    " People know the finding reference; Karta's internal IDs stay out of the text
    lv_long = |{ lv_long }{ cl_abap_char_utilities=>newline }{ cl_abap_char_utilities=>newline }| &&
              |Raised by Karta| &&
              |{ COND string( WHEN is_rec-external_ref IS NOT INITIAL THEN | from { is_rec-external_ref }| ) }| &&
              |, run by { sy-uname }.|.

    ls_header-short_text = lv_text.
    IF lv_objtype = 'EAMS_EQUI'.
      ls_header-equipment = lv_equnr.
    ELSE.
      ls_header-funct_loc = lv_techobj.
    ENDIF.

    " Long text: SAP's notification text shows 72 characters a line. Break at a space,
    " never inside a word. '*' starts a paragraph and ' ' continues it, so SAP's editor
    " can rewrap the words.
    DATA lv_format TYPE c LENGTH 2.
    DATA lv_cut    TYPE i.
    SPLIT lv_long AT cl_abap_char_utilities=>newline INTO TABLE DATA(lt_lines).
    LOOP AT lt_lines INTO DATA(lv_line).
      lv_format = '*'.
      lv_format = '*'.
      DO.
        IF strlen( lv_line ) > 72.
          " Last space within the first 73 characters; a word longer than that is cut
          lv_cut = find( val = substring( val = lv_line len = 73 ) sub = ` ` occ = -1 ).
          IF lv_cut <= 0.
            lv_cut = 72.
          ENDIF.
        ELSE.
          lv_cut = strlen( lv_line ).
        ENDIF.
        IF strlen( lv_line ) > 72.
          " Last space within the first 73 characters; a word longer than that is cut
          lv_cut = find( val = substring( val = lv_line len = 73 ) sub = ` ` occ = -1 ).
          IF lv_cut <= 0.
            lv_cut = 72.
          ENDIF.
        ELSE.
          lv_cut = strlen( lv_line ).
        ENDIF.
        APPEND VALUE #( objtype    = 'QMEL'
                        format_col = lv_format
                        text_line  = substring( val = lv_line len = lv_cut ) )
                        format_col = lv_format
                        text_line  = substring( val = lv_line len = lv_cut ) )
          TO lt_longtext.
        lv_format = ' '.
        lv_line = shift_left( val = substring( val = lv_line off = lv_cut ) sub = ` ` ).
        IF lv_line IS INITIAL.
        lv_format = ' '.
        lv_line = shift_left( val = substring( val = lv_line off = lv_cut ) sub = ` ` ).
        IF lv_line IS INITIAL.
          EXIT.
        ENDIF.
      ENDDO.
    ENDLOOP.

    " Damage code only when it maps to a code configured in the PM catalogue
    IF ls_params-damage_code IS NOT INITIAL.
      SELECT SINGLE code_group, damage_code FROM /adit/kdmg
        WHERE karta_code = @( to_upper( ls_params-damage_code ) )
        INTO @DATA(ls_damage).
      IF sy-subrc = 0.
        lt_item = VALUE #( ( item_key     = '0001'
                             item_sort_no = '0001'
                             descript     = lv_text
                             d_codegrp    = ls_damage-code_group
                             d_code       = ls_damage-damage_code ) ).
      ENDIF.
    ENDIF.

    " A wrong parameter type (CX_SY_DYN_CALL_*) arrives wrapped in CX_SY_NO_HANDLER, whose
    " text doesn't say where. Report the function, the original error and its position.
    DATA lv_call TYPE string.
    TRY.
        lv_call = 'BAPI_ALM_NOTIF_CREATE'.
        CALL FUNCTION 'BAPI_ALM_NOTIF_CREATE'
          EXPORTING
            notif_type         = lv_type
            notifheader        = ls_header
          IMPORTING
            notifheader_export = ls_created
          TABLES
            notitem            = lt_item
            longtexts          = lt_longtext
            return             = lt_return.

        IF NOT line_exists( lt_return[ type = 'E' ] ) AND NOT line_exists( lt_return[ type = 'A' ] ).
          CLEAR lt_return.
          lv_call = 'BAPI_ALM_NOTIF_SAVE'.
          CALL FUNCTION 'BAPI_ALM_NOTIF_SAVE'
            EXPORTING
              number      = ls_created-notif_no
            IMPORTING
              notifheader = ls_saved
            TABLES
              return      = lt_return.
        ENDIF.
      CATCH cx_root INTO DATA(lx_call).
        DATA(lx_inner) = lx_call.
        WHILE lx_inner->previous IS BOUND.
          lx_inner = lx_inner->previous.
        ENDWHILE.
        lx_inner->get_source_position( IMPORTING include_name = DATA(lv_include)
                                                 source_line  = DATA(lv_line_no) ).
        CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
        rs_result-message = |{ lv_call }: { lx_inner->get_text( ) } ({ lv_include } line { lv_line_no })|.
        RETURN.
    ENDTRY.

    LOOP AT lt_return INTO DATA(ls_return) WHERE type = 'E' OR type = 'A'.
      rs_result-message = ls_return-message.
      EXIT.
    ENDLOOP.
    IF rs_result-message IS NOT INITIAL OR ls_saved-notif_no IS INITIAL.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      IF rs_result-message IS INITIAL.
        rs_result-message = |Notification could not be created on { ls_params-asset }|.
      ENDIF.
      RETURN.
    ENDIF.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = abap_true.

    " ALPHA = OUT keeps the field length; condense drops the padding blanks
    DATA(lv_number) = condense( |{ ls_saved-notif_no ALPHA = OUT }| ).
    rs_result = VALUE #( ok       = abap_true
                         document = lv_number
                         message  = |Notification { lv_number } created on { ls_params-asset }| ).
    IF lv_also_open IS NOT INITIAL.
      rs_result-message = |{ rs_result-message }. Also open: { lv_also_open }|.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
