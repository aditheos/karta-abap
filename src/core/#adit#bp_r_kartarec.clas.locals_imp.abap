"! Run and Reject for Karta recommendations. Neither action changes SAP data itself:
"! Run marks the row RUNNING, and after the person's save the saver starts a background
"! process (bgPF, same user) that runs the fix and records the result.
CLASS lhc_recommendation DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Recommendation RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Recommendation RESULT result.

    METHODS run FOR MODIFY
      IMPORTING keys FOR ACTION Recommendation~run RESULT result.

    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Recommendation~reject RESULT result.
ENDCLASS.


CLASS lhc_recommendation IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Access to the app is controlled by its business role (service authorisation)
    IF requested_authorizations-%action-run = if_abap_behv=>mk-on.
      result-%action-run = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%action-reject = if_abap_behv=>mk-on.
      result-%action-reject = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF /adit/r_kartarec IN LOCAL MODE
      ENTITY Recommendation
        FIELDS ( Status FixId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_recs).

    result = VALUE #( FOR ls_rec IN lt_recs
                      LET is_new = xsdbool( ls_rec-Status = /adit/cl_karta_sync=>status-new ) IN
                      ( %tky           = ls_rec-%tky
                        %action-run    = COND #( WHEN is_new = abap_true
                                                  AND /adit/cl_karta_fix_run=>is_runnable( ls_rec-FixId ) = abap_true
                                                 THEN if_abap_behv=>fc-o-enabled
                                                 ELSE if_abap_behv=>fc-o-disabled )
                        %action-reject = COND #( WHEN is_new = abap_true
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
      IF ls_rec-Status <> /adit/cl_karta_sync=>status-new.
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
      APPEND VALUE #( %tky          = ls_rec-%tky
                      Status        = /adit/cl_karta_sync=>status-running
                      ProcessedBy   = sy-uname
                      ProcessedAt   = lv_now
                      ResultMessage = |Started by { sy-uname }| ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF /adit/r_kartarec IN LOCAL MODE
        ENTITY Recommendation
          UPDATE FIELDS ( Status ProcessedBy ProcessedAt ResultMessage ) WITH lt_update.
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
      IF ls_rec-Status <> /adit/cl_karta_sync=>status-new.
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
                      ProcessedBy   = sy-uname
                      ProcessedAt   = lv_now
                      ResultMessage = lv_reason ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF /adit/r_kartarec IN LOCAL MODE
        ENTITY Recommendation
          UPDATE FIELDS ( Status ProcessedBy ProcessedAt ResultMessage ) WITH lt_update.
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
