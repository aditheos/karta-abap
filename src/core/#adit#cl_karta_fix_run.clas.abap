"! <p class="shorttext synchronized">Karta: run a fix a person started (bgPF)</p>
"! Started by the Run action of the Karta recommendations app, after the person's
"! save, as a background process under that person's user. Runs the one SAP change
"! the fix stands for, commits it and records the result on /ADIT/KREC. The sync job
"! then reports the outcome to Karta. Only runs rows in status RUNNING.
CLASS /adit/cl_karta_fix_run DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_bgmc_op_single_tx_uncontr.

    CONSTANTS:
      BEGIN OF fix,
        pm_create_notification TYPE /adit/krec-fix_id VALUE 'PM_CREATE_NOTIFICATION',
        idoc_reprocess         TYPE /adit/krec-fix_id VALUE 'IDOC_REPROCESS',
      END OF fix.

    "! Fixes implemented outside CORE, created by class name (classic ABAP in /ADIT/KARTA_EXT)
    CONSTANTS c_idoc_fix_class TYPE seoclsname VALUE '/ADIT/CL_KARTA_FIX_IDOC'.

    "! Fixes a person can run from the app. Everything else is acknowledged or rejected.
    CLASS-METHODS is_runnable
      IMPORTING iv_fix_id         TYPE /adit/krec-fix_id
      RETURNING VALUE(rv_runnable) TYPE abap_boolean.

    METHODS constructor
      IMPORTING iv_rec_id TYPE /adit/krec-rec_id.

    "! Run the fix now (also used directly by tests)
    METHODS run.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_notif_params,
        asset       TYPE string,
        damage_code TYPE string,
        description TYPE string,
      END OF ty_notif_params,
      ty_result TYPE /adit/if_karta_fix=>ty_result.

    DATA mv_rec_id TYPE /adit/krec-rec_id.

    METHODS create_notification
      IMPORTING is_rec           TYPE /adit/krec
      RETURNING VALUE(rs_result) TYPE ty_result.

    METHODS finish
      IMPORTING is_result TYPE ty_result.
"! Run a fix whose code lives in another package, by class name
    METHODS run_external
      IMPORTING iv_class         TYPE seoclsname
                is_rec           TYPE /adit/krec
      RETURNING VALUE(rs_result) TYPE ty_result.
ENDCLASS.



CLASS /adit/cl_karta_fix_run IMPLEMENTATION.

  METHOD is_runnable.
    rv_runnable = xsdbool( iv_fix_id = fix-pm_create_notification
                        OR iv_fix_id = fix-idoc_reprocess ).
  ENDMETHOD.


  METHOD constructor.
    mv_rec_id = iv_rec_id.
  ENDMETHOD.


  METHOD if_bgmc_op_single_tx_uncontr~execute.
    run( ).
  ENDMETHOD.


  METHOD run.
    DATA ls_result TYPE ty_result.

    SELECT SINGLE * FROM /adit/krec WHERE rec_id = @mv_rec_id INTO @DATA(ls_rec).
    IF sy-subrc <> 0 OR ls_rec-status <> /adit/cl_karta_sync=>status-running.
      RETURN.
    ENDIF.

    TRY.
        CASE ls_rec-fix_id.
          WHEN fix-pm_create_notification.
            ls_result = create_notification( ls_rec ).
          WHEN fix-idoc_reprocess.
            ls_result = run_external( iv_class = c_idoc_fix_class
                                      is_rec   = ls_rec ).
          WHEN OTHERS.
            MESSAGE e007(/adit/karta) WITH ls_rec-fix_id INTO ls_result-message.
        ENDCASE.
      CATCH cx_root INTO DATA(lx_error).
        ls_result = VALUE #( ok = abap_false message = lx_error->get_text( ) ).
    ENDTRY.

    finish( ls_result ).
  ENDMETHOD.


  METHOD create_notification.
    DATA ls_params    TYPE ty_notif_params.
    DATA lv_equnr     TYPE equnr.
    DATA lv_techobj   TYPE string.
    DATA lv_techobj_int TYPE string.
    DATA lv_objtype   TYPE c LENGTH 10.
    DATA lv_text      TYPE c LENGTH 40.
    DATA lv_long      TYPE string.
    DATA lv_also_open TYPE string.
    DATA lt_notif     TYPE TABLE FOR CREATE i_maintenancenotificationtp_3\\maintenancenotification.
    DATA lt_item      TYPE TABLE FOR CREATE i_maintenancenotificationtp_3\\maintenancenotification\_item.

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
    SELECT MaintenanceNotification FROM i_maintenancenotificationtp_3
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

    lt_notif = VALUE #( ( %cid                         = 'NOTIF'
                          NotificationType             = lv_type
                          NotificationText             = lv_text
                          MaintRequestEditableLongText = lv_long
                          TechnicalObject              = lv_techobj
                          TechObjIsEquipOrFuncnlLoc    = lv_objtype ) ).

    " Damage code only when it maps to a code configured in the PM catalogue
    IF ls_params-damage_code IS NOT INITIAL.
      SELECT SINGLE code_group, damage_code FROM /adit/kdmg
        WHERE karta_code = @( to_upper( ls_params-damage_code ) )
        INTO @DATA(ls_damage).
      IF sy-subrc = 0.
        lt_item = VALUE #( ( %cid_ref = 'NOTIF'
                             %target  = VALUE #( ( %cid                        = 'ITEM'
                                                   MaintNotifItemText          = lv_text
                                                   MaintNotifDamageCodeGroup   = ls_damage-code_group
                                                   MaintNotificationDamageCode = ls_damage-damage_code ) ) ) ).
      ENDIF.
    ENDIF.

    MODIFY ENTITIES OF i_maintenancenotificationtp_3
      ENTITY MaintenanceNotification
        CREATE FIELDS ( NotificationType NotificationText MaintRequestEditableLongText
                        TechnicalObject TechObjIsEquipOrFuncnlLoc )
          WITH lt_notif
        CREATE BY \_Item FIELDS ( MaintNotifItemText MaintNotifDamageCodeGroup MaintNotificationDamageCode )
          WITH lt_item
      MAPPED DATA(ls_mapped)
      FAILED DATA(ls_failed)
      REPORTED DATA(ls_reported).

    IF ls_failed IS NOT INITIAL.
      ROLLBACK ENTITIES.
      LOOP AT ls_reported-maintenancenotification INTO DATA(ls_msg) WHERE %msg IS BOUND.
        rs_result-message = ls_msg-%msg->if_message~get_text( ).
        EXIT.
      ENDLOOP.
      IF rs_result-message IS INITIAL.
        rs_result-message = |Notification could not be created on { ls_params-asset }|.
      ENDIF.
      RETURN.
    ENDIF.

    COMMIT ENTITIES BEGIN
      RESPONSE OF i_maintenancenotificationtp_3
        FAILED DATA(ls_commit_failed)
        REPORTED DATA(ls_commit_reported).

    IF ls_commit_failed IS INITIAL AND ls_mapped-maintenancenotification IS NOT INITIAL.
      CONVERT KEY OF i_maintenancenotificationtp_3
        FROM ls_mapped-maintenancenotification[ 1 ]-%pid
        TO DATA(ls_key).
    ENDIF.
    COMMIT ENTITIES END.

    IF ls_commit_failed IS NOT INITIAL.
      LOOP AT ls_commit_reported-maintenancenotification INTO DATA(ls_cmsg) WHERE %msg IS BOUND.
        rs_result-message = ls_cmsg-%msg->if_message~get_text( ).
        EXIT.
      ENDLOOP.
      IF rs_result-message IS INITIAL.
        rs_result-message = |Notification save failed on { ls_params-asset }|.
      ENDIF.
      RETURN.
    ENDIF.

    " ALPHA = OUT keeps the field length; condense drops the padding blanks
    DATA(lv_number) = condense( |{ ls_key-MaintenanceNotification ALPHA = OUT }| ).
    rs_result = VALUE #( ok       = abap_true
                         document = lv_number
                         message  = |Notification { lv_number } created on { ls_params-asset }| ).
    IF lv_also_open IS NOT INITIAL.
      rs_result-message = |{ rs_result-message }. Also open: { lv_also_open }|.
    ENDIF.
  ENDMETHOD.


  METHOD finish.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    UPDATE /adit/krec
      SET status             = @( COND #( WHEN is_result-ok = abap_true
                                          THEN /adit/cl_karta_sync=>status-executed
                                          ELSE /adit/cl_karta_sync=>status-failed ) ),
          sap_document       = @is_result-document,
          result_msg         = @is_result-message,
          local_last_changed = @lv_now,
          last_changed       = @lv_now
      WHERE rec_id = @mv_rec_id
        AND status = @/adit/cl_karta_sync=>status-running.
    COMMIT WORK.
  ENDMETHOD.

  METHOD run_external.
    DATA lo_fix TYPE REF TO /adit/if_karta_fix.
    TRY.
        CREATE OBJECT lo_fix TYPE (iv_class).
      CATCH cx_sy_create_object_error.
        rs_result-message = |Fix { is_rec-fix_id } is not installed in this system ({ iv_class })|.
        RETURN.
    ENDTRY.
    rs_result = lo_fix->execute( is_rec ).
  ENDMETHOD.
ENDCLASS.
