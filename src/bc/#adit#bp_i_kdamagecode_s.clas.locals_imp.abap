"! Transport access for this configuration, S/4HANA 2023 style.
"! 2025 uses mbc_cp_api=>rap_bc_api( ), which does not exist on 2023.
CLASS lhc_rap_tdat_cts DEFINITION FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS get
      RETURNING VALUE(result) TYPE REF TO if_mbc_cp_rap_tdat_cts.
ENDCLASS.

CLASS lhc_rap_tdat_cts IMPLEMENTATION.
  METHOD get.
    result = mbc_cp_api=>rap_tdat_cts(
      tdat_name              = '/ADIT/KDAMAGECODE'
      table_entity_relations = VALUE #( ( table = '/ADIT/KDMG' entity = 'DamageCode' ) ) ).
  ENDMETHOD.
ENDCLASS.

CLASS LHC_/ADIT/I_KDAMAGECODE_S DEFINITION FINAL INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.
    METHODS:
      GET_INSTANCE_FEATURES FOR INSTANCE FEATURES
        IMPORTING
          KEYS REQUEST requested_features FOR DamageCodeAll
        RESULT result,
      SELECTCUSTOMIZINGTRANSPTREQ FOR MODIFY
        IMPORTING
          KEYS FOR ACTION DamageCodeAll~SelectCustomizingTransptReq
        RESULT result,
      GET_GLOBAL_AUTHORIZATIONS FOR GLOBAL AUTHORIZATION
        IMPORTING
           REQUEST requested_authorizations FOR DamageCodeAll
        RESULT result,
      EDIT FOR MODIFY
        IMPORTING
          KEYS FOR ACTION DamageCodeAll~edit.
ENDCLASS.

CLASS LHC_/ADIT/I_KDAMAGECODE_S IMPLEMENTATION.
  METHOD GET_INSTANCE_FEATURES.
    DATA(edit_flag) = COND #( WHEN lhc_rap_tdat_cts=>get( )->is_editable( ) = abap_true
                              THEN if_abap_behv=>fc-o-enabled
                              ELSE if_abap_behv=>fc-o-disabled ).
    DATA(transport_allowed) = lhc_rap_tdat_cts=>get( )->is_transport_allowed( ).

    " The transport is set through the action only, and only while editing
    result = VALUE #( FOR key IN keys
      ( %tky                                = key-%tky
        %action-edit                        = edit_flag
        %assoc-_DamageCode = edit_flag
        %field-TransportRequestID           = if_abap_behv=>fc-f-read_only
        %action-SelectCustomizingTransptReq = COND #( WHEN transport_allowed = abap_true
                                                       AND key-%is_draft = if_abap_behv=>mk-on
                                                      THEN if_abap_behv=>fc-o-enabled
                                                      ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.
  METHOD SELECTCUSTOMIZINGTRANSPTREQ.
    MODIFY ENTITIES OF /ADIT/I_KDamageCode_S IN LOCAL MODE
      ENTITY DamageCodeAll
        UPDATE FIELDS ( TransportRequestID )
        WITH VALUE #( FOR key IN keys
                      ( %tky               = key-%tky
                        TransportRequestID = key-%param-TransportRequestID ) ).

    READ ENTITIES OF /ADIT/I_KDamageCode_S IN LOCAL MODE
      ENTITY DamageCodeAll
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(entities).

    result = VALUE #( FOR entity IN entities
                      ( %tky   = entity-%tky
                        %param = entity ) ).
  ENDMETHOD.
  METHOD GET_GLOBAL_AUTHORIZATIONS.
    " Change rights: S_TABU_NAM on the CDS view, ACTVT 02 (same roles as on 2025)
    AUTHORITY-CHECK OBJECT 'S_TABU_NAM'
      ID 'ACTVT' FIELD '02'
      ID 'TABLE' FIELD '/ADIT/I_KDAMAGECODE'.
    DATA(auth) = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized ).
    result-%update                             = auth.
    result-%action-edit                        = auth.
    result-%action-SelectCustomizingTransptReq = auth.
  ENDMETHOD.
  METHOD EDIT.
    " 2023 has no API to propose a default transport: the user selects it
    RETURN.
  ENDMETHOD.
ENDCLASS.
CLASS LSC_/ADIT/I_KDAMAGECODE_S DEFINITION FINAL INHERITING FROM CL_ABAP_BEHAVIOR_SAVER.
  PROTECTED SECTION.
    METHODS:
      SAVE_MODIFIED REDEFINITION.
ENDCLASS.

CLASS LSC_/ADIT/I_KDAMAGECODE_S IMPLEMENTATION.
  METHOD SAVE_MODIFIED.
    DATA(transport_request) = VALUE #( update-damagecodeall[ 1 ]-TransportRequestID OPTIONAL ).
    IF transport_request IS NOT INITIAL.
      lhc_rap_tdat_cts=>get( )->record_changes(
        transport_request = transport_request
        create            = REF #( create )
        update            = REF #( update )
        delete            = REF #( delete ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
CLASS LHC_/ADIT/I_KDAMAGECODE DEFINITION FINAL INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.
    METHODS:
      VALIDATEDATACONSISTENCY FOR VALIDATE ON SAVE
        IMPORTING
          KEYS FOR DamageCode~ValidateDataConsistency,
      GET_GLOBAL_FEATURES FOR GLOBAL FEATURES
        IMPORTING
          REQUEST REQUESTED_FEATURES FOR DamageCode
        RESULT result,
      VALIDATETRANSPORTREQUEST FOR VALIDATE ON SAVE
        IMPORTING
          KEYS_DAMAGECODEALL FOR DamageCodeAll~ValidateTransportRequest
          KEYS_DAMAGECODE FOR DamageCode~ValidateTransportRequest.
ENDCLASS.

CLASS LHC_/ADIT/I_KDAMAGECODE IMPLEMENTATION.
  METHOD VALIDATEDATACONSISTENCY.
    " No fixed-value fields: code group and code come from the value helps
    RETURN.
  ENDMETHOD.
  METHOD GET_GLOBAL_FEATURES.
    DATA(edit_flag) = COND #( WHEN lhc_rap_tdat_cts=>get( )->is_editable( ) = abap_true
                              THEN if_abap_behv=>fc-o-enabled
                              ELSE if_abap_behv=>fc-o-disabled ).
    result-%update = edit_flag.
    result-%delete = edit_flag.
  ENDMETHOD.
  METHOD VALIDATETRANSPORTREQUEST.
    DATA change TYPE REQUEST FOR CHANGE /ADIT/I_KDamageCode_S.

    " Only rows are recorded; the singleton itself holds nothing to transport
    IF keys_DamageCode IS INITIAL.
      RETURN.
    ENDIF.

    " Selected transport: read from the draft, as SAP's 2023 wizard does
    SELECT SINGLE TransportRequestID
      FROM /ADIT/D_KDMG_S
      WHERE SingletonID = 1
      INTO @DATA(transport_request).

    lhc_rap_tdat_cts=>get( )->validate_changes(
      transport_request = transport_request
      table             = '/ADIT/KDMG'
      keys              = REF #( keys_DamageCode )
      reported          = REF #( reported )
      failed            = REF #( failed )
      change            = REF #( change-damagecode ) ).
  ENDMETHOD.
ENDCLASS.
