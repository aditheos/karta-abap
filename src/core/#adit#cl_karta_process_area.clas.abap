"! <p class="shorttext synchronized">Karta: derive the business process area (ADR-011)</p>
"! Decides which business process area (Asset Management, Procurement, Finance, ...) a
"! recommendation belongs to. Authorisation object /ADIT/KREC checks this area.
"! The area comes only from SAP's own data and the rules in /ADIT/KPAMAP, never from Karta:
"! Karta's classification is an LLM's and must not decide who may see a record.
"! Lookup, most specific first:
"!   1. source type + qualifier with direction (IDoc: MESTYP:DIRECT, e.g. ORDERS:2)
"!   2. source type + qualifier (IDoc message type, application log object)
"!   3. source type with empty qualifier
"!   4. IT, so an unmatched record never reaches a business user by accident
CLASS /adit/cl_karta_process_area DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CONSTANTS c_fallback TYPE /adit/k_process_area VALUE 'IT'.

    METHODS derive
      IMPORTING iv_source_type        TYPE /adit/krec-source_type
                iv_object_type        TYPE /adit/krec-object_type
                iv_object_key         TYPE /adit/krec-object_key
      RETURNING VALUE(rv_area)        TYPE /adit/k_process_area.

  PRIVATE SECTION.
    TYPES tt_qualifier TYPE STANDARD TABLE OF /adit/k_area_qualifier WITH EMPTY KEY.

    "! Qualifiers to try for this object, most specific first (without the empty one)
    METHODS qualifiers
      IMPORTING iv_object_type      TYPE /adit/krec-object_type
                iv_object_key       TYPE /adit/krec-object_key
      RETURNING VALUE(rt_qualifier) TYPE tt_qualifier.
ENDCLASS.


CLASS /adit/cl_karta_process_area IMPLEMENTATION.

  METHOD derive.
    DATA(lt_qualifier) = qualifiers( iv_object_type = iv_object_type
                                     iv_object_key  = iv_object_key ).
    APPEND INITIAL LINE TO lt_qualifier.  " default rule for the source type

    LOOP AT lt_qualifier INTO DATA(lv_qualifier).
      SELECT SINGLE process_area FROM /adit/kpamap
        WHERE source_type = @iv_source_type
          AND qualifier   = @lv_qualifier
        INTO @rv_area.
      IF sy-subrc = 0 AND rv_area IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDLOOP.

    rv_area = c_fallback.
  ENDMETHOD.


  METHOD qualifiers.
    CASE iv_object_type.
      WHEN 'EDIDC'.
        " IDoc: message type and direction from the control record
        IF iv_object_key CO '0123456789 ' AND iv_object_key IS NOT INITIAL.
          DATA(lv_docnum) = CONV edi_docnum( condense( iv_object_key ) ).
          SELECT SINGLE mestyp, direct FROM edidc
            WHERE docnum = @lv_docnum
            INTO @DATA(ls_idoc).
          IF sy-subrc = 0.
            rt_qualifier = VALUE #( ( |{ ls_idoc-mestyp }:{ ls_idoc-direct }| )
                                    ( CONV #( ls_idoc-mestyp ) ) ).
          ENDIF.
        ENDIF.

      WHEN 'BALHDR'.
        " Application log: log object (log numbers are stored with leading zeros)
        DATA(lv_lognumber) = CONV balognr( |{ condense( iv_object_key ) ALPHA = IN WIDTH = 20 }| ).
        SELECT SINGLE object FROM balhdr
          WHERE lognumber = @lv_lognumber
          INTO @DATA(lv_object).
        IF sy-subrc = 0.
          rt_qualifier = VALUE #( ( CONV #( lv_object ) ) ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
