"! Turns the fix parameters Karta sends as JSON ({"sales_document":"4711","requested_limit":"50000"})
"! into text a person can read ("Sales document: 4711, Requested limit: 50000").
"! Calculates the virtual element FixParametersText of /ADIT/C_KARTAREC.
CLASS /adit/cl_karta_param_text DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_sadl_exit_calc_element_read.

    "! Readable text for a flat JSON object; returns the input unchanged if it can't be parsed
    CLASS-METHODS format
      IMPORTING iv_json        TYPE string
      RETURNING VALUE(rv_text) TYPE string.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_row,
             fixparameters     TYPE string,
             fixparameterstext TYPE string,
           END OF ty_row,
           tt_row TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY.

    "! requested_limit -> Requested limit
    CLASS-METHODS label
      IMPORTING iv_key          TYPE string
      RETURNING VALUE(rv_label) TYPE string.
ENDCLASS.


CLASS /adit/cl_karta_param_text IMPLEMENTATION.

  METHOD if_sadl_exit_calc_element_read~get_calculation_info.
    IF line_exists( it_requested_calc_elements[ table_line = 'FIXPARAMETERSTEXT' ] ).
      et_requested_orig_elements = VALUE #( ( CONV #( 'FIXPARAMETERS' ) ) ).
    ENDIF.
  ENDMETHOD.


  METHOD if_sadl_exit_calc_element_read~calculate.
    DATA(lt_rows) = CORRESPONDING tt_row( it_original_data ).
    LOOP AT lt_rows ASSIGNING FIELD-SYMBOL(<ls_row>).
      <ls_row>-fixparameterstext = format( <ls_row>-fixparameters ).
    ENDLOOP.
    ct_calculated_data = CORRESPONDING #( lt_rows ).
  ENDMETHOD.


  METHOD format.
    IF iv_json IS INITIAL.
      RETURN.
    ENDIF.

    DATA lt_parts TYPE string_table.
    DATA lv_key TYPE string.

    TRY.
        DATA(lo_reader) = cl_sxml_string_reader=>create( cl_abap_conv_codepage=>create_out( )->convert( iv_json ) ).
        DO.
          DATA(lo_node) = lo_reader->read_next_node( ).
          IF lo_node IS INITIAL.
            EXIT.
          ENDIF.
          CASE lo_node->type.
            WHEN if_sxml_node=>co_nt_element_open.
              DATA(lo_name) = CAST if_sxml_open_element( lo_node )->get_attribute_value( 'name' ).
              lv_key = COND #( WHEN lo_name IS BOUND THEN lo_name->get_value( ) ).
            WHEN if_sxml_node=>co_nt_value.
              IF lv_key IS NOT INITIAL.
                APPEND |{ label( lv_key ) }: { CAST if_sxml_value_node( lo_node )->get_value( ) }| TO lt_parts.
                CLEAR lv_key.
              ENDIF.
          ENDCASE.
        ENDDO.
      CATCH cx_root.
        rv_text = iv_json.
        RETURN.
    ENDTRY.

    rv_text = concat_lines_of( table = lt_parts sep = `, ` ).
  ENDMETHOD.


  METHOD label.
    rv_label = replace( val = iv_key sub = `_` with = ` ` occ = 0 ).
    IF strlen( rv_label ) > 0.
      rv_label = to_upper( rv_label(1) ) && substring( val = rv_label off = 1 ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
