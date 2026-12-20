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
      tdat_name              = '/ADIT/KIDOCRULE'
      table_entity_relations = VALUE #( ( table = '/ADIT/KIDOCF' entity = 'IDocRule' ) ) ).
  ENDMETHOD.
ENDCLASS.

CLASS LHC_/ADIT/I_KIDOCRULE_S DEFINITION FINAL INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.
    METHODS:
      GET_INSTANCE_FEATURES FOR INSTANCE FEATURES
        IMPORTING
          KEYS REQUEST requested_features FOR IDocRuleAll
        RESULT result,
      SELECTCUSTOMIZINGTRANSPTREQ FOR MODIFY
        IMPORTING
          KEYS FOR ACTION IDocRuleAll~SelectCustomizingTransptReq
        RESULT result,
      GET_GLOBAL_AUTHORIZATIONS FOR GLOBAL AUTHORIZATION
        IMPORTING
           REQUEST requested_authorizations FOR IDocRuleAll
        RESULT result,
      EDIT FOR MODIFY
        IMPORTING
          KEYS FOR ACTION IDocRuleAll~edit.
ENDCLASS.

CLASS LHC_/ADIT/I_KIDOCRULE_S IMPLEMENTATION.
  METHOD GET_INSTANCE_FEATURES.
    DATA(edit_flag) = COND #( WHEN lhc_rap_tdat_cts=>get( )->is_editable( ) = abap_true
                              THEN if_abap_behv=>fc-o-enabled
                              ELSE if_abap_behv=>fc-o-disabled ).
    DATA(transport_allowed) = lhc_rap_tdat_cts=>get( )->is_transport_allowed( ).

    " The transport is set through the action only, and only while editing
    result = VALUE #( FOR key IN keys
      ( %tky                                = key-%tky
        %action-edit                        = edit_flag
        %assoc-_IDocRule = edit_flag
        %field-TransportRequestID           = if_abap_behv=>fc-f-read_only
        %action-SelectCustomizingTransptReq = COND #( WHEN transport_allowed = abap_true
                                                       AND key-%is_draft = if_abap_behv=>mk-on
                                                      THEN if_abap_behv=>fc-o-enabled
                                                      ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.
  METHOD SELECTCUSTOMIZINGTRANSPTREQ.
    MODIFY ENTITIES OF /ADIT/I_KIDocRule_S IN LOCAL MODE
      ENTITY IDocRuleAll
        UPDATE FIELDS ( TransportRequestID )
        WITH VALUE #( FOR key IN keys
                      ( %tky               = key-%tky
                        TransportRequestID = key-%param-TransportRequestID ) ).

    READ ENTITIES OF /ADIT/I_KIDocRule_S IN LOCAL MODE
      ENTITY IDocRuleAll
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
      ID 'TABLE' FIELD '/ADIT/I_KIDOCRULE'.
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
CLASS LSC_/ADIT/I_KIDOCRULE_S DEFINITION FINAL INHERITING FROM CL_ABAP_BEHAVIOR_SAVER.
  PROTECTED SECTION.
    METHODS:
      SAVE_MODIFIED REDEFINITION.
ENDCLASS.

CLASS LSC_/ADIT/I_KIDOCRULE_S IMPLEMENTATION.
  METHOD SAVE_MODIFIED.
    DATA(transport_request) = VALUE #( update-idocruleall[ 1 ]-TransportRequestID OPTIONAL ).
    IF transport_request IS NOT INITIAL.
      lhc_rap_tdat_cts=>get( )->record_changes(
        transport_request = transport_request
        create            = REF #( create )
        update            = REF #( update )
        delete            = REF #( delete ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
CLASS LHC_/ADIT/I_KIDOCRULE DEFINITION FINAL INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.
    METHODS:
      VALIDATEDATACONSISTENCY FOR VALIDATE ON SAVE
        IMPORTING
          KEYS FOR IDocRule~ValidateDataConsistency,
      GET_GLOBAL_FEATURES FOR GLOBAL FEATURES
        IMPORTING
          REQUEST REQUESTED_FEATURES FOR IDocRule
        RESULT result,
      VALIDATETRANSPORTREQUEST FOR VALIDATE ON SAVE
        IMPORTING
          KEYS_IDOCRULEALL FOR IDocRuleAll~ValidateTransportRequest
          KEYS_IDOCRULE FOR IDocRule~ValidateTransportRequest.
ENDCLASS.

CLASS LHC_/ADIT/I_KIDOCRULE IMPLEMENTATION.
  METHOD VALIDATEDATACONSISTENCY.
    READ ENTITIES OF /ADIT/I_KIDocRule_S IN LOCAL MODE
      ENTITY IDocRule
        FIELDS ( Direct InclExcl ) WITH CORRESPONDING #( keys )
      RESULT DATA(rules).

    " Allowed values: the same lists as the value helps on the screen
    SELECT FROM /ADIT/I_KIdocDirectionVH FIELDS Direction INTO TABLE @DATA(allowed_direct).
    SELECT FROM /ADIT/I_KInclExclVH FIELDS InclExcl INTO TABLE @DATA(allowed_inclexcl).

    LOOP AT rules ASSIGNING FIELD-SYMBOL(<rule>).
      IF NOT line_exists( allowed_direct[ Direction = <rule>-Direct ] ).
        APPEND VALUE #( %tky = <rule>-%tky ) TO failed-idocrule.
        APPEND VALUE #( %tky = <rule>-%tky
                        %element-Direct = if_abap_behv=>mk-on
                        %msg = new_message_with_text(
                          severity = if_abap_behv_message=>severity-error
                          text     = |Value "{ <rule>-Direct }" is not allowed for Direction| ) ) TO reported-idocrule.
      ENDIF.
      IF NOT line_exists( allowed_inclexcl[ InclExcl = <rule>-InclExcl ] ).
        APPEND VALUE #( %tky = <rule>-%tky ) TO failed-idocrule.
        APPEND VALUE #( %tky = <rule>-%tky
                        %element-InclExcl = if_abap_behv=>mk-on
                        %msg = new_message_with_text(
                          severity = if_abap_behv_message=>severity-error
                          text     = |Value "{ <rule>-InclExcl }" is not allowed for Include/Exclude| ) ) TO reported-idocrule.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
  METHOD GET_GLOBAL_FEATURES.
    DATA(edit_flag) = COND #( WHEN lhc_rap_tdat_cts=>get( )->is_editable( ) = abap_true
                              THEN if_abap_behv=>fc-o-enabled
                              ELSE if_abap_behv=>fc-o-disabled ).
    result-%update = edit_flag.
    result-%delete = edit_flag.
  ENDMETHOD.
  METHOD VALIDATETRANSPORTREQUEST.
    DATA change TYPE REQUEST FOR CHANGE /ADIT/I_KIDocRule_S.

    " Only rows are recorded; the singleton itself holds nothing to transport
    IF keys_IDocRule IS INITIAL.
      RETURN.
    ENDIF.

    " Selected transport: read from the draft, as SAP's 2023 wizard does
    SELECT SINGLE TransportRequestID
      FROM /ADIT/D_KIDOCF_S
      WHERE SingletonID = 1
      INTO @DATA(transport_request).

    lhc_rap_tdat_cts=>get( )->validate_changes(
      transport_request = transport_request
      table             = '/ADIT/KIDOCF'
      keys              = REF #( keys_IDocRule )
      reported          = REF #( reported )
      failed            = REF #( failed )
      change            = REF #( change-idocrule ) ).
  ENDMETHOD.
ENDCLASS.
