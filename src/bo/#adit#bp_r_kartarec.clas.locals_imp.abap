"! Run, Confirm, Hand off and Reject for Karta recommendations. None of them changes SAP data
"! itself: Run marks the row RUNNING, and after the person's save the saver starts a background
"! process (bgPF, same user) that runs the fix and records the result.
"! Confirm records a person's decision, or work they do in SAP themselves (ADR-010).
"! Hand off records the ticket the person raised for a fix that isn't done in SAP.
"! Who may do it: authorisation object /ADIT/KREC, ACTVT 16, per business process area and
"! exception source (ADR-011). Which rows a person sees: access control /ADIT/R_KARTAREC.
CLASS lhc_recommendation DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS c_actvt_process TYPE activ_auth VALUE '16'.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Recommendation RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Recommendation RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Recommendation RESULT result.

    METHODS run FOR MODIFY
      IMPORTING keys FOR ACTION Recommendation~run RESULT result.

    METHODS confirm FOR MODIFY
      IMPORTING keys FOR ACTION Recommendation~confirm RESULT result.

    METHODS handoff FOR MODIFY
      IMPORTING keys FOR ACTION Recommendation~handOff RESULT result.

    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Recommendation~reject RESULT result.

    "! Confirm fits fixes whose work is a decision or done by a person in SAP. Karta's
    "! destination only decides the button; a runnable fix is never confirmed.
    CLASS-METHODS is_confirmable
      IMPORTING iv_destination TYPE /adit/krec-destination
                iv_fix_id      TYPE /adit/krec-fix_id
      RETURNING VALUE(rv_ok)   TYPE abap_bool.
ENDCLASS.


CLASS lhc_recommendation IMPLEMENTATION.

  METHOD get_global_authorizations.
    " May the user process recommendations in any area at all? Hides the buttons for display users.
    AUTHORITY-CHECK OBJECT '/ADIT/KREC'
      ID '/ADIT/KPA' DUMMY
      ID '/ADIT/KST' DUMMY
      ID 'ACTVT'     FIELD c_actvt_process.
    DATA(lv_auth) = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed
                                              ELSE if_abap_behv=>auth-unauthorized ).

    IF requested_authorizations-%action-run = if_abap_behv=>mk-on.
      result-%action-run = lv_auth.
    ENDIF.
    IF requested_authorizations-%action-confirm = if_abap_behv=>mk-on.
      result-%action-confirm = lv_auth.
    ENDIF.
    IF requested_authorizations-%action-handOff = if_abap_behv=>mk-on.
      result-%action-handOff = lv_auth.
    ENDIF.
    IF requested_authorizations-%action-reject = if_abap_behv=>mk-on.
      result-%action-reject = lv_auth.
    ENDIF.
  ENDMETHOD.


  METHOD get_instance_authorizations.
    " May the user process this recommendation's business process area and exception source?
    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation
        FIELDS ( ProcessArea SourceType ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_recs)
      FAILED failed.

    LOOP AT lt_recs INTO DATA(ls_rec).
      AUTHORITY-CHECK OBJECT '/ADIT/KREC'
        ID '/ADIT/KPA' FIELD ls_rec-ProcessArea
        ID '/ADIT/KST' FIELD ls_rec-SourceType
        ID 'ACTVT'     FIELD c_actvt_process.
      DATA(lv_auth) = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed
                                                ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky            = ls_rec-%tky
                      %action-run     = lv_auth
                      %action-confirm = lv_auth
                      %action-handOff = lv_auth
                      %action-reject  = lv_auth ) TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_rec-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = |No authorisation for area { ls_rec-ProcessArea }, source { ls_rec-SourceType }| ) )
          TO reported-recommendation.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD is_confirmable.
    rv_ok = xsdbool( ( iv_destination = /adit/cl_karta_sync=>destination-decision
                    OR iv_destination = /adit/cl_karta_sync=>destination-sap_person )
                   AND /adit/cl_karta_fix_run=>is_runnable( iv_fix_id ) = abap_false ).
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation
        FIELDS ( Status FixId Destination ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_recs).

    " Hand off stays available on every fix SAP can't run: the ticket is the fallback (ADR-010).
    " A failed fix stays open: run it again (e.g. once the authorisation is there), hand it off
    " even though SAP could run it, or reject it.
    result = VALUE #( FOR ls_rec IN lt_recs
                      LET is_open     = /adit/cl_karta_sync=>is_open( ls_rec-Status )
                          has_failed  = xsdbool( ls_rec-Status = /adit/cl_karta_sync=>status-failed )
                          is_runnable = /adit/cl_karta_fix_run=>is_runnable( ls_rec-FixId )
                          can_confirm = is_confirmable( iv_destination = ls_rec-Destination
                                                        iv_fix_id      = ls_rec-FixId ) IN
                      ( %tky            = ls_rec-%tky
                        %action-run     = COND #( WHEN is_open = abap_true AND is_runnable = abap_true
                                                  THEN if_abap_behv=>fc-o-enabled
                                                  ELSE if_abap_behv=>fc-o-disabled )
                        %action-confirm = COND #( WHEN is_open = abap_true AND can_confirm = abap_true
                                                  THEN if_abap_behv=>fc-o-enabled
                                                  ELSE if_abap_behv=>fc-o-disabled )
                        %action-handOff = COND #( WHEN has_failed = abap_true
                                                    OR ( is_open = abap_true AND is_runnable = abap_false )
                                                  THEN if_abap_behv=>fc-o-enabled
                                                  ELSE if_abap_behv=>fc-o-disabled )
                        %action-reject  = COND #( WHEN is_open = abap_true
                                                  THEN if_abap_behv=>fc-o-enabled
                                                  ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD run.
    DATA lt_update TYPE TABLE FOR UPDATE /adit/r_kartarec\\Recommendation.
    DATA lv_now    TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation
        FIELDS ( Status FixId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_recs).

    LOOP AT lt_recs INTO DATA(ls_rec).
      IF /adit/cl_karta_sync=>is_open( ls_rec-Status ) = abap_false.
        APPEND VALUE #( %tky = ls_rec-%tky ) TO failed-recommendation.
        APPEND VALUE #( %tky = ls_rec-%tky
                        %msg = new_message( id       = '/ADIT/KARTA'
                                            number   = '006'
                                            severity = if_abap_behv_message=>severity-error ) )
          TO reported-recommendation.
        CONTINUE.
      ENDIF.
      IF /adit/cl_karta_fix_run=>is_runnable( ls_rec-FixId ) = abap_false.
        APPEND VALUE #( %tky = ls_rec-%tky ) TO failed-recommendation.
        APPEND VALUE #( %tky = ls_rec-%tky
                        %msg = new_message( id       = '/ADIT/KARTA'
                                            number   = '007'
                                            severity = if_abap_behv_message=>severity-error ) )
          TO reported-recommendation.
        CONTINUE.
      ENDIF.
      " OutcomeSent back to false: after a failed attempt, Karta must get the new outcome too
      APPEND VALUE #( %tky          = ls_rec-%tky
                      Status        = /adit/cl_karta_sync=>status-running
                      OutcomeSent   = abap_false
                      ProcessedBy   = sy-uname
                      ProcessedAt   = lv_now
                      ResultMessage = |Started by { sy-uname }| ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF /adit/r_kartarec IN LOCAL MODE
        ENTITY Recommendation
          UPDATE FIELDS ( Status OutcomeSent ProcessedBy ProcessedAt ResultMessage ) WITH lt_update.
    ENDIF.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation ALL FIELDS WITH CORRESPONDING #( lt_update )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.


  METHOD confirm.
    DATA lt_update TYPE TABLE FOR UPDATE /adit/r_kartarec\\Recommendation.
    DATA lv_now    TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation
        FIELDS ( Status FixId Destination ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_recs).

    LOOP AT lt_recs INTO DATA(ls_rec).
      DATA(lv_note) = condense( keys[ KEY id %tky = ls_rec-%tky ]-%param-Note ).
      DATA(lv_msgno) = COND symsgno(
        WHEN /adit/cl_karta_sync=>is_open( ls_rec-Status ) = abap_false THEN '006'
        WHEN is_confirmable( iv_destination = ls_rec-Destination
                             iv_fix_id      = ls_rec-FixId ) = abap_false THEN '012' ).
      IF lv_msgno IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_rec-%tky ) TO failed-recommendation.
        APPEND VALUE #( %tky = ls_rec-%tky
                        %msg = new_message( id       = '/ADIT/KARTA'
                                            number   = lv_msgno
                                            severity = if_abap_behv_message=>severity-error ) )
          TO reported-recommendation.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( %tky          = ls_rec-%tky
                      Status        = /adit/cl_karta_sync=>status-confirmed
                      OutcomeSent   = abap_false
                      ProcessedBy   = sy-uname
                      ProcessedAt   = lv_now
                      ResultMessage = COND #( WHEN lv_note IS NOT INITIAL THEN lv_note
                                              ELSE |Confirmed by { sy-uname }| ) ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF /adit/r_kartarec IN LOCAL MODE
        ENTITY Recommendation
          UPDATE FIELDS ( Status OutcomeSent ProcessedBy ProcessedAt ResultMessage ) WITH lt_update.
    ENDIF.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation ALL FIELDS WITH CORRESPONDING #( lt_update )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.


  METHOD handoff.
    DATA lt_update TYPE TABLE FOR UPDATE /adit/r_kartarec\\Recommendation.
    DATA lv_now    TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation
        FIELDS ( Status FixId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_recs).

    LOOP AT lt_recs INTO DATA(ls_rec).
      DATA(ls_param) = keys[ KEY id %tky = ls_rec-%tky ]-%param.
      DATA(lv_ticket_ref) = condense( ls_param-TicketRef ).
      " A fix SAP can run is handed off only after it failed there
      DATA(lv_msgno) = COND symsgno(
        WHEN /adit/cl_karta_sync=>is_open( ls_rec-Status ) = abap_false       THEN '006'
        WHEN /adit/cl_karta_fix_run=>is_runnable( ls_rec-FixId ) = abap_true
         AND ls_rec-Status <> /adit/cl_karta_sync=>status-failed              THEN '009'
        WHEN ls_param-TicketType IS INITIAL                                   THEN '010'
        WHEN ls_rec-FixId = 'ESCALATE' AND lv_ticket_ref IS INITIAL           THEN '011' ).
      IF lv_msgno IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_rec-%tky ) TO failed-recommendation.
        APPEND VALUE #( %tky = ls_rec-%tky
                        %msg = new_message( id       = '/ADIT/KARTA'
                                            number   = lv_msgno
                                            severity = if_abap_behv_message=>severity-error ) )
          TO reported-recommendation.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( %tky          = ls_rec-%tky
                      Status        = /adit/cl_karta_sync=>status-handed_off
                      OutcomeSent   = abap_false
                      TicketType    = ls_param-TicketType
                      TicketRef     = lv_ticket_ref
                      ProcessedBy   = sy-uname
                      ProcessedAt   = lv_now
                      ResultMessage = condense( ls_param-Note ) ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF /adit/r_kartarec IN LOCAL MODE
        ENTITY Recommendation
          UPDATE FIELDS ( Status OutcomeSent TicketType TicketRef ProcessedBy ProcessedAt ResultMessage )
          WITH lt_update.
    ENDIF.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation ALL FIELDS WITH CORRESPONDING #( lt_update )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.


  METHOD reject.
    DATA lt_update TYPE TABLE FOR UPDATE /adit/r_kartarec\\Recommendation.
    DATA lv_now    TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation
        FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_recs).

    LOOP AT lt_recs INTO DATA(ls_rec).
      DATA(lv_reason) = condense( keys[ KEY id %tky = ls_rec-%tky ]-%param-Reason ).
      IF /adit/cl_karta_sync=>is_open( ls_rec-Status ) = abap_false.
        APPEND VALUE #( %tky = ls_rec-%tky ) TO failed-recommendation.
        APPEND VALUE #( %tky = ls_rec-%tky
                        %msg = new_message( id       = '/ADIT/KARTA'
                                            number   = '006'
                                            severity = if_abap_behv_message=>severity-error ) )
          TO reported-recommendation.
        CONTINUE.
      ENDIF.
      IF lv_reason IS INITIAL.
        APPEND VALUE #( %tky = ls_rec-%tky ) TO failed-recommendation.
        APPEND VALUE #( %tky = ls_rec-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = 'Enter a reason for rejecting' ) )
          TO reported-recommendation.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( %tky          = ls_rec-%tky
                      Status        = /adit/cl_karta_sync=>status-rejected
                      OutcomeSent   = abap_false
                      ProcessedBy   = sy-uname
                      ProcessedAt   = lv_now
                      ResultMessage = lv_reason ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF /adit/r_kartarec IN LOCAL MODE
        ENTITY Recommendation
          UPDATE FIELDS ( Status OutcomeSent ProcessedBy ProcessedAt ResultMessage ) WITH lt_update.
    ENDIF.

    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation ALL FIELDS WITH CORRESPONDING #( lt_update )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

ENDCLASS.


"! After the save: start one background process per recommendation the person ran.
CLASS lsc_recommendation DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_recommendation IMPLEMENTATION.

  METHOD save_modified.
    LOOP AT update-recommendation INTO DATA(ls_upd)
         WHERE %control-Status = if_abap_behv=>mk-on
           AND Status          = /adit/cl_karta_sync=>status-running.
      TRY.
          cl_bgmc_process_factory=>get_default( )->create(
            )->set_name( |Karta fix { ls_upd-RecommendationId }|
            )->set_operation_tx_uncontrolled( NEW /adit/cl_karta_fix_run( ls_upd-RecommendationId )
            )->save_for_execution( ).
        CATCH cx_bgmc INTO DATA(lx_bgmc).
          APPEND VALUE #( RecommendationId = ls_upd-RecommendationId
                          %msg = new_message( id       = '/ADIT/KARTA'
                                              number   = '008'
                                              severity = if_abap_behv_message=>severity-error
                                              v1       = ls_upd-RecommendationId
                                              v2       = lx_bgmc->get_text( ) ) )
            TO reported-recommendation.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
