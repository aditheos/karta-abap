"! <p class="shorttext synchronized">Karta: HTTP client for the Mode 1 contract</p>
"! Calls Karta through the SM59 HTTP destination named in /ADIT/KCFG. SAP always
"! calls Karta; Karta never calls SAP. Contract: Karta repo, docs/contracts.
"! The destination holds the logon (user = Mode 1 system ID, password = key).
CLASS /adit/cl_karta_client DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_recommendation,
        recommendation_id TYPE string,
        exception_id      TYPE string,
        external_ref      TYPE string,
        source_type       TYPE string,
        object_type       TYPE string,
        object_key        TYPE string,
        fix_id            TYPE string,
        fix_description   TYPE string,
        "! Who carries the fix out (ADR-010); decides the buttons, never what is runnable
        destination       TYPE string,
        parameters        TYPE REF TO data,
        root_cause_class  TYPE string,
        confidence        TYPE string,
        root_cause        TYPE string,
        justification     TYPE string,
        created_at        TYPE string,
      END OF ty_recommendation,
      tt_recommendation TYPE STANDARD TABLE OF ty_recommendation WITH EMPTY KEY,

      "! RECEIVED, EXECUTED, REJECTED, FAILED, HANDED_OFF or CONFIRMED.
      "! ticket_type / ticket_ref only for HANDED_OFF (empty fields aren't sent).
      BEGIN OF ty_outcome,
        status       TYPE string,
        executed_by  TYPE string,
        executed_at  TYPE string,
        sap_document TYPE string,
        message      TYPE string,
        ticket_type  TYPE string,
        ticket_ref   TYPE string,
      END OF ty_outcome,

      BEGIN OF ty_pushed_exception,
        external_ref  TYPE string,
        source_type   TYPE string,
        module        TYPE string,
        severity      TYPE string,
        object_type   TYPE string,
        object_key    TYPE string,
        error_code    TYPE string,
        error_message TYPE string,
        occurred_at   TYPE string,
        payload       TYPE REF TO data,
        evidence      TYPE REF TO data,
      END OF ty_pushed_exception,
      tt_pushed_exception TYPE STANDARD TABLE OF ty_pushed_exception WITH EMPTY KEY,

      BEGIN OF ty_push,
        exceptions    TYPE tt_pushed_exception,
        addon_version TYPE string,
      END OF ty_push,

      BEGIN OF ty_push_result,
        external_ref TYPE string,
        exception_id TYPE string,
        duplicate    TYPE abap_bool,
      END OF ty_push_result,
      tt_push_result TYPE STANDARD TABLE OF ty_push_result WITH EMPTY KEY.

    CONSTANTS addon_version TYPE string VALUE '0.3.0'.

    "! @parameter iv_cfg_id | Settings row in /ADIT/KCFG
    "! @raising /adit/cx_karta | Settings missing or inactive
    METHODS constructor
      IMPORTING iv_cfg_id TYPE /adit/kcfg-cfg_id DEFAULT 'DEFAULT'
      RAISING   /adit/cx_karta.

    "! Recommendations Karta has for this system that it hasn't acknowledged yet
    METHODS get_recommendations
      IMPORTING iv_limit                  TYPE i DEFAULT 50
      RETURNING VALUE(rt_recommendations) TYPE tt_recommendation
      RAISING   /adit/cx_karta.

    "! Report RECEIVED, or what the person did (EXECUTED / REJECTED / FAILED / HANDED_OFF /
    "! CONFIRMED)
    METHODS report_outcome
      IMPORTING iv_recommendation_id TYPE csequence
                is_outcome           TYPE ty_outcome
      RAISING   /adit/cx_karta.

    METHODS push_exceptions
      IMPORTING is_push           TYPE ty_push
      RETURNING VALUE(rt_results) TYPE tt_push_result
      RAISING   /adit/cx_karta.

    CLASS-METHODS to_iso_timestamp
      IMPORTING iv_timestamp  TYPE timestampl
      RETURNING VALUE(rv_iso) TYPE string.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_recommendation_list,
        recommendations TYPE tt_recommendation,
      END OF ty_recommendation_list,
      BEGIN OF ty_push_result_list,
        accepted TYPE tt_push_result,
      END OF ty_push_result_list.

    DATA ms_cfg TYPE /adit/kcfg.

    METHODS call
      IMPORTING iv_method      TYPE string
                iv_path        TYPE string
                iv_body        TYPE string OPTIONAL
      RETURNING VALUE(rv_body) TYPE string
      RAISING   /adit/cx_karta.
ENDCLASS.


CLASS /adit/cl_karta_client IMPLEMENTATION.

  METHOD constructor.
    SELECT SINGLE * FROM /adit/kcfg
      WHERE cfg_id = @iv_cfg_id
        AND is_active = @abap_true
      INTO @ms_cfg.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE /adit/cx_karta MESSAGE e002(/adit/karta) WITH iv_cfg_id.
    ENDIF.
  ENDMETHOD.


  METHOD get_recommendations.
    DATA ls_list TYPE ty_recommendation_list.
    DATA(lv_json) = call( iv_method = `GET`
                          iv_path   = |/mode1/recommendations?limit={ iv_limit }| ).
    /ui2/cl_json=>deserialize( EXPORTING json        = lv_json
                                         pretty_name = /ui2/cl_json=>pretty_mode-low_case
                               CHANGING  data        = ls_list ).
    rt_recommendations = ls_list-recommendations.
  ENDMETHOD.


  METHOD report_outcome.
    DATA(lv_body) = /ui2/cl_json=>serialize( data        = is_outcome
                                             pretty_name = /ui2/cl_json=>pretty_mode-low_case
                                             compress    = abap_true ).
    call( iv_method = `POST`
          iv_path   = |/mode1/recommendations/{ iv_recommendation_id }/outcome|
          iv_body   = lv_body ).
  ENDMETHOD.


  METHOD push_exceptions.
    DATA ls_result TYPE ty_push_result_list.
    DATA(ls_push) = is_push.
    IF ls_push-addon_version IS INITIAL.
      ls_push-addon_version = addon_version.
    ENDIF.
    DATA(lv_body) = /ui2/cl_json=>serialize( data        = ls_push
                                             pretty_name = /ui2/cl_json=>pretty_mode-low_case
                                             compress    = abap_true ).
    DATA(lv_json) = call( iv_method = `POST`
                          iv_path   = `/mode1/exceptions`
                          iv_body   = lv_body ).
    /ui2/cl_json=>deserialize( EXPORTING json        = lv_json
                                         pretty_name = /ui2/cl_json=>pretty_mode-low_case
                               CHANGING  data        = ls_result ).
    rt_results = ls_result-accepted.
  ENDMETHOD.


  METHOD call.
    DATA lo_http TYPE REF TO if_http_client.

    cl_http_client=>create_by_destination(
      EXPORTING  destination = ms_cfg-rfc_dest
      IMPORTING  client      = lo_http
      EXCEPTIONS OTHERS      = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE /adit/cx_karta MESSAGE e003(/adit/karta)
        WITH ms_cfg-rfc_dest 'destination missing or not authorised'.
    ENDIF.

    lo_http->request->set_method( iv_method ).
    cl_http_utility=>set_request_uri( request = lo_http->request
                                      uri     = iv_path ).
    lo_http->request->set_header_field( name  = 'Accept'
                                        value = 'application/json' ).
    IF iv_body IS NOT INITIAL.
      lo_http->request->set_content_type( 'application/json' ).
      lo_http->request->set_cdata( iv_body ).
    ENDIF.

    lo_http->send( EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc = 0.
      lo_http->receive( EXCEPTIONS OTHERS = 1 ).
    ENDIF.
    IF sy-subrc <> 0.
      lo_http->get_last_error( IMPORTING message = DATA(lv_error) ).
      lo_http->close( ).
      RAISE EXCEPTION TYPE /adit/cx_karta MESSAGE e003(/adit/karta)
        WITH ms_cfg-rfc_dest lv_error.
    ENDIF.

    lo_http->response->get_status( IMPORTING code = DATA(lv_code) ).
    rv_body = lo_http->response->get_cdata( ).
    lo_http->close( ).

    IF lv_code < 200 OR lv_code >= 300.
      " Status and body go along, so callers can tell e.g. 'not found' from other errors
      RAISE EXCEPTION TYPE /adit/cx_karta MESSAGE e004(/adit/karta)
        WITH lv_code iv_path rv_body
        EXPORTING http_status = lv_code
                  response    = rv_body.
    ENDIF.
  ENDMETHOD.


  METHOD to_iso_timestamp.
    CONVERT TIME STAMP iv_timestamp TIME ZONE 'UTC' INTO DATE DATA(lv_date) TIME DATA(lv_time).
    rv_iso = |{ lv_date(4) }-{ lv_date+4(2) }-{ lv_date+6(2) }| &&
             |T{ lv_time(2) }:{ lv_time+2(2) }:{ lv_time+4(2) }Z|.
  ENDMETHOD.

ENDCLASS.
