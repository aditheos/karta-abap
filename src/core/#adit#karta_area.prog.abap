*&---------------------------------------------------------------------*
*& Karta: derive the business process area again (ADR-011)
*& Run after changing the rules in /ADIT/KPAMAP, so recommendations that
*& are still open move to the right team. Without "all open", only rows
*& without an area are filled (e.g. rows stored before ADR-011).
*& Finished recommendations keep their area.
*&---------------------------------------------------------------------*
REPORT /adit/karta_area.

PARAMETERS: p_open AS CHECKBOX DEFAULT space,
            p_test AS CHECKBOX DEFAULT 'X'.

START-OF-SELECTION.
  " Moves recommendations between teams: display for a test run, change for the real one
  DATA(lv_actvt) = COND activ_auth( WHEN p_test = abap_true THEN '03' ELSE '02' ).
  AUTHORITY-CHECK OBJECT 'S_TABU_NAM'
    ID 'ACTVT' FIELD lv_actvt
    ID 'TABLE' FIELD '/ADIT/KREC'.
  IF sy-subrc <> 0.
    MESSAGE s013(/adit/karta) WITH '/ADIT/KREC' lv_actvt DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  IF p_open = abap_true.
    SELECT rec_id, source_type, object_type, object_key, process_area, status
      FROM /adit/krec
      WHERE status IN ( @/adit/cl_karta_sync=>status-new, @/adit/cl_karta_sync=>status-failed )
         OR process_area = @space
      INTO TABLE @DATA(lt_rec).
  ELSE.
    SELECT rec_id, source_type, object_type, object_key, process_area, status
      FROM /adit/krec
      WHERE process_area = @space
      INTO TABLE @lt_rec.
  ENDIF.

  DATA(lo_area) = NEW /adit/cl_karta_process_area( ).
  DATA(lv_changed) = 0.

  LOOP AT lt_rec INTO DATA(ls_rec).
    DATA(lv_area) = lo_area->derive( iv_source_type = ls_rec-source_type
                                     iv_object_type = ls_rec-object_type
                                     iv_object_key  = ls_rec-object_key ).
    IF lv_area = ls_rec-process_area.
      CONTINUE.
    ENDIF.
    WRITE: / ls_rec-rec_id, ls_rec-source_type, ls_rec-status,
             ls_rec-process_area, '->', lv_area.
    IF p_test = abap_false.
      UPDATE /adit/krec SET process_area = @lv_area WHERE rec_id = @ls_rec-rec_id.
    ENDIF.
    lv_changed += 1.
  ENDLOOP.

  IF p_test = abap_false.
    COMMIT WORK.
  ENDIF.
  SKIP.
  WRITE: / |{ lines( lt_rec ) } checked, { lv_changed } |,
           COND string( WHEN p_test = abap_true THEN `would change (test run)` ELSE `changed` ).
