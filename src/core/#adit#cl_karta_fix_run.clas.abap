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
    "! S/4HANA 2023: the notification fix uses classic BAPIs, so it lives in /ADIT/KARTA_EXT
    CONSTANTS c_notif_fix_class TYPE seoclsname VALUE '/ADIT/CL_KARTA_FIX_NOTIF'.

    "! Fixes a person can run from the app. Everything else is acknowledged or rejected.
    CLASS-METHODS is_runnable
      IMPORTING iv_fix_id         TYPE /adit/krec-fix_id
      RETURNING VALUE(rv_runnable) TYPE abap_boolean.

    METHODS constructor
      IMPORTING iv_rec_id TYPE /adit/krec-rec_id.

    "! Run the fix now (also used directly by tests)
    METHODS run.

  PRIVATE SECTION.
    TYPES ty_result TYPE /adit/if_karta_fix=>ty_result.

    DATA mv_rec_id TYPE /adit/krec-rec_id.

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
            ls_result = run_external( iv_class = c_notif_fix_class
                                      is_rec   = ls_rec ).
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
