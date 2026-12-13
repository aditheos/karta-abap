CLASS LHC_/ADIT/R_KCONNECTION DEFINITION INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.
    METHODS:
      GET_GLOBAL_AUTHORIZATIONS FOR GLOBAL AUTHORIZATION
        IMPORTING
           REQUEST requested_authorizations FOR ConnectionSetting
        RESULT result.
ENDCLASS.

CLASS LHC_/ADIT/R_KCONNECTION IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Same authorisation as the SM30 maintenance: S_TABU_NAM on the table
    AUTHORITY-CHECK OBJECT 'S_TABU_NAM'
      ID 'ACTVT' FIELD '02'
      ID 'TABLE' FIELD '/ADIT/KCFG'.
    DATA(lv_auth) = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed
                                              ELSE if_abap_behv=>auth-unauthorized ).
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = lv_auth.
    ENDIF.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = lv_auth.
    ENDIF.
    IF requested_authorizations-%delete = if_abap_behv=>mk-on.
      result-%delete = lv_auth.
    ENDIF.
    IF requested_authorizations-%action-Edit = if_abap_behv=>mk-on.
      result-%action-Edit = lv_auth.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
