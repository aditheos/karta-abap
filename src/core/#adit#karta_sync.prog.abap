*&---------------------------------------------------------------------*
*& Karta: sync recommendations with Karta (Mode 1)
*& Schedule in SM36 every few minutes (see /ADIT/KCFG-POLL_MINUTES).
*& Collects new fix recommendations and reports outcomes back to Karta.
*& It never runs a fix: a person does, from the Karta recommendations app.
*&---------------------------------------------------------------------*
REPORT /adit/karta_sync.

PARAMETERS p_cfg TYPE /adit/kcfg-cfg_id DEFAULT 'DEFAULT'.

START-OF-SELECTION.
  TRY.
      DATA(gs_result) = NEW /adit/cl_karta_sync( iv_cfg_id = p_cfg )->run( ).
    CATCH /adit/cx_karta INTO DATA(gx_error).
      MESSAGE gx_error TYPE 'E'.
  ENDTRY.

  WRITE: / 'Recommendations collected:', gs_result-collected,
         / 'Acknowledged to Karta:    ', gs_result-acknowledged,
         / 'Outcomes reported:        ', gs_result-outcomes_sent.

  LOOP AT gs_result-errors INTO DATA(gv_error).
    WRITE / gv_error.
    MESSAGE gv_error TYPE 'S' DISPLAY LIKE 'W'.
  ENDLOOP.
