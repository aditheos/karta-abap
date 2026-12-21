"! <p class="shorttext synchronized">Karta: reprocess an IDoc (classic ABAP, as BD87)</p>
"! IDOC_REPROCESS: passes an inbound IDoc in status 51 to the application again, in the
"! background, exactly as BD87 / RBDMANI2 do (IDOC_MANUAL_INPUT without dialog). SAP's
"! own IDoc authorisation check applies to the person who clicked Run.
"! Checks right before running that the IDoc is still inbound and still in error.
"! Classic ABAP (EDIDC/EDIDS, IDOC_MANUAL_INPUT): on-prem/PCE only.
CLASS /adit/cl_karta_fix_idoc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /adit/if_karta_fix.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_params,
        idoc_number TYPE string,
      END OF ty_params.

    CONSTANTS:
      c_inbound     TYPE edi_direct VALUE '2',
      c_appl_error  TYPE edi_status VALUE '51',
      c_appl_posted TYPE edi_status VALUE '53'.

    "! Text of the IDoc's latest status record, as BD87 shows it
    METHODS latest_status_text
      IMPORTING iv_docnum      TYPE edi_docnum
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.


CLASS /adit/cl_karta_fix_idoc IMPLEMENTATION.

  METHOD /adit/if_karta_fix~execute.
    DATA ls_params TYPE ty_params.
    DATA lv_docnum TYPE edi_docnum.

    IF is_rec-fix_params IS NOT INITIAL.
      /ui2/cl_json=>deserialize( EXPORTING json = is_rec-fix_params
                                 CHANGING  data = ls_params ).
    ENDIF.
    DATA(lv_key) = condense( COND string( WHEN ls_params-idoc_number IS NOT INITIAL
                                          THEN ls_params-idoc_number
                                          ELSE is_rec-object_key ) ).
    IF lv_key IS INITIAL OR lv_key CN '0123456789'.
      rs_result-message = |Fix { is_rec-fix_id } has no valid IDoc number|.
      RETURN.
    ENDIF.
    lv_docnum = lv_key.

    " Preconditions, checked again right before running
    SELECT SINGLE direct, status FROM edidc WHERE docnum = @lv_docnum INTO @DATA(ls_before).
    IF sy-subrc <> 0.
      rs_result-message = |IDoc { lv_docnum ALPHA = OUT } does not exist|.
      RETURN.
    ENDIF.
    IF ls_before-direct <> c_inbound.
      rs_result-message = |IDoc { lv_docnum ALPHA = OUT } is outbound; only inbound IDocs are reprocessed|.
      RETURN.
    ENDIF.
    IF ls_before-status = c_appl_posted.
      " Someone (or a retry job) already fixed it: nothing to do, but the goal is reached
      rs_result = VALUE #( ok       = abap_true
                           document = condense( |{ lv_docnum ALPHA = OUT }| )
                           message  = |IDoc { lv_docnum ALPHA = OUT } was already posted| ).
      RETURN.
    ENDIF.
    IF ls_before-status <> c_appl_error.
      rs_result-message = |IDoc { lv_docnum ALPHA = OUT } is in status { ls_before-status }, not 51|.
      RETURN.
    ENDIF.

    " Same call as BD87 / RBDMANI2 in the background
    CALL FUNCTION 'IDOC_MANUAL_INPUT'
      EXPORTING
        idoc_number     = lv_docnum
        input_exception = '0'
        no_dialog       = abap_true
      EXCEPTIONS
        no_authorization = 1
        OTHERS           = 2.
    DATA(lv_subrc) = sy-subrc.
    IF lv_subrc = 1.
      ROLLBACK WORK.
      rs_result-message = |No authorisation to reprocess IDoc { lv_docnum ALPHA = OUT }|.
      RETURN.
    ENDIF.
    COMMIT WORK AND WAIT.

    SELECT SINGLE status FROM edidc WHERE docnum = @lv_docnum INTO @DATA(lv_after).
    DATA(lv_text) = latest_status_text( lv_docnum ).
    IF lv_after = c_appl_posted.
      rs_result = VALUE #( ok       = abap_true
                           document = condense( |{ lv_docnum ALPHA = OUT }| )
                           message  = |IDoc { lv_docnum ALPHA = OUT } posted: { lv_text }| ).
    ELSE.
      rs_result-message = |IDoc { lv_docnum ALPHA = OUT } still in status { lv_after }: { lv_text }|.
    ENDIF.
  ENDMETHOD.


  METHOD latest_status_text.
    SELECT statxt, stamid, stamno, stapa1, stapa2, stapa3, stapa4
      FROM edids
      WHERE docnum = @iv_docnum
      ORDER BY countr DESCENDING
      INTO @DATA(ls_status)
      UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF ls_status-stamid IS NOT INITIAL.
      MESSAGE ID ls_status-stamid TYPE 'E' NUMBER ls_status-stamno
        WITH ls_status-stapa1 ls_status-stapa2 ls_status-stapa3 ls_status-stapa4
        INTO rv_text.
    ELSE.
      rv_text = ls_status-statxt.
    ENDIF.
    rv_text = condense( rv_text ).
  ENDMETHOD.

ENDCLASS.
