"! Fills the Karta code lists and their English texts:
"! source types (/ADIT/KSRC), root cause classes (/ADIT/KCAUSE) and SAP object types (/ADIT/KOBJ).
"! Safe to run again: rows are written with MODIFY. Run with F9 in ADT.
CLASS /adit/cl_karta_code_texts DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_code,
             code TYPE string,
             text TYPE val_text,
           END OF ty_code,
           tt_code TYPE STANDARD TABLE OF ty_code WITH EMPTY KEY.

    CONSTANTS c_langu TYPE spras VALUE 'E'.

    METHODS source_types RETURNING VALUE(rt_code) TYPE tt_code.
    METHODS cause_classes RETURNING VALUE(rt_code) TYPE tt_code.
    METHODS object_types RETURNING VALUE(rt_code) TYPE tt_code.
ENDCLASS.


CLASS /adit/cl_karta_code_texts IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Check tables hold only keys, so INSERT and skip rows that already exist
    DATA(lt_src) = source_types( ).
    INSERT /adit/ksrc FROM TABLE @( VALUE #( FOR s IN lt_src ( source_type = s-code ) ) )
      ACCEPTING DUPLICATE KEYS.
    MODIFY /adit/ksrct FROM TABLE @( VALUE #( FOR s IN lt_src
                                     ( langu = c_langu source_type = s-code text = s-text ) ) ).

    DATA(lt_cause) = cause_classes( ).
    INSERT /adit/kcause FROM TABLE @( VALUE #( FOR c IN lt_cause ( root_cause_class = c-code ) ) )
      ACCEPTING DUPLICATE KEYS.
    MODIFY /adit/kcauset FROM TABLE @( VALUE #( FOR c IN lt_cause
                                       ( langu = c_langu root_cause_class = c-code text = c-text ) ) ).

    DATA(lt_obj) = object_types( ).
    INSERT /adit/kobj FROM TABLE @( VALUE #( FOR o IN lt_obj ( object_type = o-code ) ) )
      ACCEPTING DUPLICATE KEYS.
    MODIFY /adit/kobjt FROM TABLE @( VALUE #( FOR o IN lt_obj
                                     ( langu = c_langu object_type = o-code text = o-text ) ) ).

    COMMIT WORK.
    out->write( |Written: { lines( lt_src ) } source types, { lines( lt_cause ) } cause classes, | &&
                |{ lines( lt_obj ) } object types.| ).
  ENDMETHOD.


  METHOD source_types.
    " Must match SourceType in Karta (src/karta/models/enums.py)
    rt_code = VALUE #(
      ( code = `IDOC`            text = 'IDoc' )
      ( code = `AIF`             text = 'AIF message' )
      ( code = `APPLICATION_LOG` text = 'Application log' )
      ( code = `MRBR`            text = 'Blocked invoice' )
      ( code = `VKM1`            text = 'Credit block' )
      ( code = `MD06`            text = 'MRP exception' )
      ( code = `WORKFLOW`        text = 'Workflow' )
      ( code = `SHORT_DUMP`      text = 'Short dump' )
      ( code = `ALERT`           text = 'Alert' )
      ( code = `CLOUD_ALM`       text = 'Cloud ALM' )
      ( code = `BUSINESS_EVENT`  text = 'Business event' )
      ( code = `ROBOT_FINDING`   text = 'Robot inspection' ) ).
  ENDMETHOD.


  METHOD cause_classes.
    " Must match RootCauseClass in Karta (ADR-009 Decision 1, ASSET from ADR-010 Finding 10)
    rt_code = VALUE #(
      ( code = `DATA`          text = 'Data' )
      ( code = `CONFIG`        text = 'Configuration' )
      ( code = `CODE`          text = 'Program code' )
      ( code = `TEMPORARY`     text = 'Temporary' )
      ( code = `BUSINESS_HOLD` text = 'Business hold' )
      ( code = `ASSET`         text = 'Equipment condition' ) ).
  ENDMETHOD.


  METHOD object_types.
    " Object types Karta's mappers and external sources send
    rt_code = VALUE #(
      ( code = `EDIDC`   text = 'IDoc' )
      ( code = `RBKP`    text = 'Supplier invoice' )
      ( code = `VBUK`    text = 'Sales document' )
      ( code = `AIF_MSG` text = 'AIF message' )
      ( code = `BALHDR`  text = 'Application log' )
      ( code = `EQUI`    text = 'Equipment' )
      ( code = `IFLOT`   text = 'Functional location' ) ).
  ENDMETHOD.

ENDCLASS.
