"! <p class="shorttext synchronized">Karta: send exceptions, collect recommendations, report outcomes</p>
"! One cycle, run by job report /ADIT/KARTA_SYNC:
"! 1. Send new exceptions found by the active extractors (/ADIT/KEXTR) to Karta
"!    (/ADIT/CL_KARTA_PUSH; each one only once, logged in /ADIT/KPUSH).
"! 2. Collect new recommendations into /ADIT/KREC, commit, then acknowledge (RECEIVED).
"!    Karta repeats a recommendation until it is acknowledged, so IDs already stored are
"!    skipped and only acknowledged again.
"! 3. Report the outcome of recommendations a person has handled (EXECUTED / REJECTED /
"!    FAILED / HANDED_OFF / CONFIRMED) that Karta hasn't been told about yet.
"! Nothing here runs a fix: a person does, from the Karta recommendations app.
CLASS /adit/cl_karta_sync DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_result,
        exceptions_found TYPE i,
        exceptions_sent  TYPE i,
        collected        TYPE i,
        acknowledged     TYPE i,
        outcomes_sent    TYPE i,
        errors           TYPE string_table,
      END OF ty_result.

    "! Status of a recommendation in /ADIT/KREC
    CONSTANTS:
      BEGIN OF status,
        new        TYPE /adit/krec-status VALUE 'NEW',
        running    TYPE /adit/krec-status VALUE 'RUNNING',
        executed   TYPE /adit/krec-status VALUE 'EXECUTED',
        rejected   TYPE /adit/krec-status VALUE 'REJECTED',
        failed     TYPE /adit/krec-status VALUE 'FAILED',
        handed_off TYPE /adit/krec-status VALUE 'HANDED_OFF',
        confirmed  TYPE /adit/krec-status VALUE 'CONFIRMED',
      END OF status.

    "! Who carries out a fix (ADR-010), as Karta sends it
    CONSTANTS:
      BEGIN OF destination,
        sap        TYPE /adit/krec-destination VALUE 'SAP',
        sap_person TYPE /adit/krec-destination VALUE 'SAP_PERSON',
        itsm       TYPE /adit/krec-destination VALUE 'ITSM',
        robot      TYPE /adit/krec-destination VALUE 'ROBOT',
        safety     TYPE /adit/krec-destination VALUE 'SAFETY',
        decision   TYPE /adit/krec-destination VALUE 'DECISION',
      END OF destination.

    METHODS constructor
      IMPORTING iv_cfg_id TYPE /adit/kcfg-cfg_id DEFAULT 'DEFAULT'
                io_client TYPE REF TO /adit/cl_karta_client OPTIONAL
      RAISING   /adit/cx_karta.

    METHODS run
      RETURNING VALUE(rs_result) TYPE ty_result.
    "! May a person still act on it? A failed fix stays open: run again, hand off or reject.
    CLASS-METHODS is_open
      IMPORTING iv_status      TYPE /adit/krec-status
      RETURNING VALUE(rv_open) TYPE abap_bool.

  PRIVATE SECTION.
    DATA mo_client TYPE REF TO /adit/cl_karta_client.

    METHODS collect
      CHANGING cs_result TYPE ty_result.

    METHODS send_outcomes
      CHANGING cs_result TYPE ty_result.

    METHODS to_row
      IMPORTING is_rec        TYPE /adit/cl_karta_client=>ty_recommendation
      RETURNING VALUE(rs_row) TYPE /adit/krec.
ENDCLASS.


CLASS /adit/cl_karta_sync IMPLEMENTATION.

  METHOD constructor.
    mo_client = COND #( WHEN io_client IS BOUND THEN io_client
                        ELSE NEW /adit/cl_karta_client( iv_cfg_id ) ).
  ENDMETHOD.


  METHOD run.
    " 1. Send new exceptions from the active extractors (/ADIT/KEXTR)
    DATA(ls_push) = NEW /adit/cl_karta_push( mo_client )->run( ).
    rs_result-exceptions_found = ls_push-found.
    rs_result-exceptions_sent  = ls_push-sent.
    APPEND LINES OF ls_push-errors TO rs_result-errors.
    " 2. Collect recommendations, 3. report outcomes
    collect( CHANGING cs_result = rs_result ).
    send_outcomes( CHANGING cs_result = rs_result ).
  ENDMETHOD.


  METHOD collect.
    DATA lt_recs TYPE /adit/cl_karta_client=>tt_recommendation.
    TRY.
        lt_recs = mo_client->get_recommendations( ).
      CATCH /adit/cx_karta INTO DATA(lx_get).
        APPEND lx_get->get_text( ) TO cs_result-errors.
        RETURN.
    ENDTRY.

    LOOP AT lt_recs INTO DATA(ls_rec).
      DATA(lv_rec_id) = CONV /adit/krec-rec_id( ls_rec-recommendation_id ).
      SELECT SINGLE @abap_true FROM /adit/krec
        WHERE rec_id = @lv_rec_id
        INTO @DATA(lv_exists).
      IF sy-subrc <> 0.
        DATA(ls_row) = to_row( ls_rec ).
        INSERT /adit/krec FROM @ls_row.
        COMMIT WORK.
        cs_result-collected += 1.
      ENDIF.
      CLEAR lv_exists.

      TRY.
          mo_client->report_outcome( iv_recommendation_id = ls_rec-recommendation_id
                                     is_outcome           = VALUE #( status = `RECEIVED` ) ).
          UPDATE /adit/krec SET ack_sent = @abap_true WHERE rec_id = @lv_rec_id.
          COMMIT WORK.
          cs_result-acknowledged += 1.
        CATCH /adit/cx_karta INTO DATA(lx_ack).
          APPEND |{ lv_rec_id }: { lx_ack->get_text( ) }| TO cs_result-errors.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.


  METHOD send_outcomes.
    SELECT * FROM /adit/krec
      WHERE status IN ( @status-executed, @status-rejected, @status-failed, @status-handed_off,
                        @status-confirmed )
        AND outcome_sent = @abap_false
      INTO TABLE @DATA(lt_done).

    LOOP AT lt_done INTO DATA(ls_done).
      DATA(ls_outcome) = VALUE /adit/cl_karta_client=>ty_outcome(
        status       = ls_done-status
        executed_by  = ls_done-processed_by
        sap_document = ls_done-sap_document
        message      = ls_done-result_msg ).
      IF ls_done-status = status-handed_off.
        " SAP domain values are max 10 characters: WORK_REQ is WORK_REQUEST in the contract
        ls_outcome-ticket_type = SWITCH #( ls_done-ticket_type WHEN 'WORK_REQ' THEN `WORK_REQUEST`
                                                               ELSE ls_done-ticket_type ).
        ls_outcome-ticket_ref  = ls_done-ticket_ref.
      ENDIF.
      IF ls_done-processed_at IS NOT INITIAL.
        ls_outcome-executed_at = /adit/cl_karta_client=>to_iso_timestamp( ls_done-processed_at ).
      ENDIF.
      " Mark as sent only the attempt that was reported: while this runs, a person may act
      " again on a failed fix, and that new outcome must still go out with the next run.
      TRY.
          mo_client->report_outcome( iv_recommendation_id = ls_done-rec_id
                                     is_outcome           = ls_outcome ).
          UPDATE /adit/krec SET outcome_sent = @abap_true
            WHERE rec_id       = @ls_done-rec_id
              AND status       = @ls_done-status
              AND processed_at = @ls_done-processed_at.
          COMMIT WORK.
          cs_result-outcomes_sent += 1.
        CATCH /adit/cx_karta INTO DATA(lx_out).
          IF lx_out->http_status = 404 AND lx_out->response CS 'Recommendation not found'.
            " Karta no longer has this recommendation (e.g. removed in Karta): retrying
            " cannot succeed, so stop sending it. Other errors are retried next run.
            UPDATE /adit/krec SET outcome_sent = @abap_true
              WHERE rec_id       = @ls_done-rec_id
                AND status       = @ls_done-status
                AND processed_at = @ls_done-processed_at.
            COMMIT WORK.
            APPEND |{ ls_done-rec_id }: not in Karta any more, outcome not sent| TO cs_result-errors.
          ELSE.
            APPEND |{ ls_done-rec_id }: { lx_out->get_text( ) }| TO cs_result-errors.
          ENDIF.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.


  METHOD to_row.
    GET TIME STAMP FIELD DATA(lv_now).
    rs_row = VALUE #(
      rec_id             = is_rec-recommendation_id
      exception_id       = is_rec-exception_id
      external_ref       = is_rec-external_ref
      source_type        = is_rec-source_type
      object_type        = is_rec-object_type
      object_key         = is_rec-object_key
      fix_id             = is_rec-fix_id
      fix_descr          = is_rec-fix_description
      destination        = is_rec-destination
      root_cause_class   = is_rec-root_cause_class
      confidence         = is_rec-confidence
      root_cause         = is_rec-root_cause
      justification      = is_rec-justification
      status             = status-new
      created_at         = lv_now
      local_last_changed = lv_now
      last_changed       = lv_now ).
    " Business process area for authorisation: derived from SAP data, never taken from Karta
    rs_row-process_area = NEW /adit/cl_karta_process_area( )->derive(
                            iv_source_type = rs_row-source_type
                            iv_object_type = rs_row-object_type
                            iv_object_key  = rs_row-object_key ).
    IF is_rec-parameters IS BOUND.
      rs_row-fix_params = /ui2/cl_json=>serialize( data        = is_rec-parameters
                                                   pretty_name = /ui2/cl_json=>pretty_mode-low_case ).
    ENDIF.
  ENDMETHOD.

  METHOD is_open.
    rv_open = xsdbool( iv_status = status-new OR iv_status = status-failed ).
  ENDMETHOD.
ENDCLASS.
