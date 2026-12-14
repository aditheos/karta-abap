*&---------------------------------------------------------------------*
*& Karta: clear push log
*& Removes entries from the push log /ADIT/KPUSH, so the next sync sends
*& those exceptions to Karta again (if they are still in error).
*& Karta ignores exceptions it already has (same external reference), so
*& only use this after the exceptions were removed in Karta, or were never
*& received there (e.g. Karta was unreachable when the log was written).
*&---------------------------------------------------------------------*
REPORT /adit/karta_push_reset.

TABLES /adit/kpush.

PARAMETERS p_src TYPE /adit/kpush-source_type OBLIGATORY.
SELECT-OPTIONS s_ref FOR /adit/kpush-external_ref.
PARAMETERS p_date TYPE d DEFAULT sy-datum.
PARAMETERS p_test AS CHECKBOX DEFAULT abap_true.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_src.
  " F4: source types with their texts in the logon language
  SELECT s~source_type, t~text
    FROM /adit/ksrc AS s
    LEFT OUTER JOIN /adit/ksrct AS t
      ON  t~source_type = s~source_type
      AND t~langu       = @sy-langu
    ORDER BY s~source_type
    INTO TABLE @DATA(gt_src).

  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield        = 'SOURCE_TYPE'
      dynpprog        = sy-repid
      dynpnr          = sy-dynnr
      dynprofield     = 'P_SRC'
      value_org       = 'S'
    TABLES
      value_tab       = gt_src
    EXCEPTIONS
      parameter_error = 1
      no_values_found = 2
      OTHERS          = 3.
  IF sy-subrc <> 0.
    MESSAGE 'No source types found' TYPE 'S'.
  ENDIF.

START-OF-SELECTION.
  DATA gt_log  TYPE STANDARD TABLE OF /adit/kpush WITH EMPTY KEY.
  DATA lv_from TYPE timestampl.

  " Display for a test run, change for the real one: the transaction start alone isn't enough
  DATA(lv_actvt) = COND activ_auth( WHEN p_test = abap_true THEN '03' ELSE '02' ).
  AUTHORITY-CHECK OBJECT 'S_TABU_NAM'
    ID 'ACTVT' FIELD lv_actvt
    ID 'TABLE' FIELD '/ADIT/KPUSH'.
  IF sy-subrc <> 0.
    MESSAGE s013(/adit/karta) WITH '/ADIT/KPUSH' lv_actvt DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  " Entries sent on or after the given date (pushed_at is UTC)
  CONVERT DATE p_date TIME '000000' INTO TIME STAMP lv_from TIME ZONE 'UTC'.

  SELECT * FROM /adit/kpush
    WHERE source_type  = @p_src
      AND external_ref IN @s_ref
      AND pushed_at   >= @lv_from
    ORDER BY external_ref
    INTO TABLE @gt_log.

  WRITE: / |{ lines( gt_log ) } entries sent since { p_date DATE = USER }.|.
  IF gt_log IS INITIAL.
    WRITE: / 'Choose an earlier date to see older entries.'.
  ENDIF.
  IF p_test = abap_true.
    WRITE: / 'Test run: nothing deleted.'.
  ELSEIF gt_log IS NOT INITIAL.
    DELETE /adit/kpush FROM TABLE @gt_log.
    DATA(gv_deleted) = sy-dbcnt.
    COMMIT WORK.
    WRITE: / |Deleted: { gv_deleted }. The next sync sends these exceptions again.|.
  ENDIF.
  ULINE.

  LOOP AT gt_log INTO DATA(gs_log) TO 50.
    WRITE: / gs_log-external_ref, gs_log-object_key.
  ENDLOOP.
  IF lines( gt_log ) > 50.
    WRITE: / |... and { lines( gt_log ) - 50 } more|.
  ENDIF.
