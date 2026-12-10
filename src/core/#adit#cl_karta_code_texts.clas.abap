"! Fills the Karta code lists and their English texts:
"! source types (/ADIT/KSRC), root cause classes (/ADIT/KCAUSE) and SAP object types (/ADIT/KOBJ).
"! Also adds the default rules for the business process area (/ADIT/KPAMAP, ADR-011).
"! Safe to run again: code texts are written with MODIFY; area rules are only added when
"! missing, so a customer's changed rules are kept. Run with F9 in ADT.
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

    TYPES tt_area_rule TYPE STANDARD TABLE OF /adit/kpamap WITH EMPTY KEY.

    CONSTANTS c_langu TYPE spras VALUE 'E'.

    METHODS source_types RETURNING VALUE(rt_code) TYPE tt_code.
    METHODS cause_classes RETURNING VALUE(rt_code) TYPE tt_code.
    METHODS object_types RETURNING VALUE(rt_code) TYPE tt_code.
    METHODS area_rules RETURNING VALUE(rt_rule) TYPE tt_area_rule.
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

    " Customer settings: add missing default rules only, never overwrite changed ones
    DATA(lt_rule) = area_rules( ).
    INSERT /adit/kpamap FROM TABLE @lt_rule ACCEPTING DUPLICATE KEYS.
    DATA(lv_rules_added) = sy-dbcnt.

    " Extractors: delivered switched off; the customer activates each source in /ADIT/KEXTR.
    " The filters /ADIT/KIDOCF and /ADIT/KBALF are delivered empty (opt-in: nothing is sent
    " without a rule).
    DATA lt_extr TYPE STANDARD TABLE OF /adit/kextr WITH EMPTY KEY.
    lt_extr = VALUE #( ( source_type   = 'IDOC'
                         class_name    = '/ADIT/CL_KARTA_EXTRACT_IDOC'
                         is_active     = abap_false
                         lookback_days = 7
                         min_age       = 30
                         max_per_run   = 100 )
                       ( source_type   = 'APPLICATION_LOG'
                         class_name    = '/ADIT/CL_KARTA_EXTRACT_APPLOG'
                         is_active     = abap_false
                         lookback_days = 7
                         min_age       = 30
                         max_per_run   = 100 ) ).
    INSERT /adit/kextr FROM TABLE @lt_extr ACCEPTING DUPLICATE KEYS.
    DATA(lv_extr_added) = sy-dbcnt.

    COMMIT WORK.
    out->write( |Written: { lines( lt_src ) } source types, { lines( lt_cause ) } cause classes, | &&
                |{ lines( lt_obj ) } object types. Area rules added: { lv_rules_added } | &&
                |of { lines( lt_rule ) } defaults. Extractors added: { lv_extr_added } | &&
                |of { lines( lt_extr ) } (inactive).| ).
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


  METHOD area_rules.
    " Default business process area per source type (ADR-011). Qualifier:
    "   empty            default for the source type
    "   <MESTYP>         IDoc message type, both directions
    "   <MESTYP>:<DIR>   IDoc message type and direction (1 outbound, 2 inbound)
    " Sources without a matching rule fall back to IT in the sync.
    rt_rule = VALUE #(
      ( source_type = 'ROBOT_FINDING'   qualifier = ''          process_area = 'ASSET' )
      ( source_type = 'MRBR'            qualifier = ''          process_area = 'PROCURE' )
      ( source_type = 'VKM1'            qualifier = ''          process_area = 'FINANCE' )
      ( source_type = 'MD06'            qualifier = ''          process_area = 'SUPPLY' )
      ( source_type = 'SHORT_DUMP'      qualifier = ''          process_area = 'IT' )
      ( source_type = 'ALERT'           qualifier = ''          process_area = 'IT' )
      ( source_type = 'CLOUD_ALM'       qualifier = ''          process_area = 'IT' )
      ( source_type = 'IDOC'            qualifier = ''          process_area = 'IT' )
      ( source_type = 'AIF'             qualifier = ''          process_area = 'IT' )
      ( source_type = 'APPLICATION_LOG' qualifier = ''          process_area = 'IT' )
      ( source_type = 'WORKFLOW'        qualifier = ''          process_area = 'IT' )
      ( source_type = 'BUSINESS_EVENT'  qualifier = ''          process_area = 'IT' )
      " IDoc: sales vs. procurement depends on the direction
      ( source_type = 'IDOC' qualifier = 'ORDERS:2'  process_area = 'SALES' )
      ( source_type = 'IDOC' qualifier = 'ORDERS:1'  process_area = 'PROCURE' )
      ( source_type = 'IDOC' qualifier = 'ORDCHG:2'  process_area = 'SALES' )
      ( source_type = 'IDOC' qualifier = 'ORDCHG:1'  process_area = 'PROCURE' )
      ( source_type = 'IDOC' qualifier = 'ORDRSP:2'  process_area = 'PROCURE' )
      ( source_type = 'IDOC' qualifier = 'ORDRSP:1'  process_area = 'SALES' )
      ( source_type = 'IDOC' qualifier = 'INVOIC:2'  process_area = 'PROCURE' )
      ( source_type = 'IDOC' qualifier = 'INVOIC:1'  process_area = 'SALES' )
      ( source_type = 'IDOC' qualifier = 'DESADV'    process_area = 'SUPPLY' )
      ( source_type = 'IDOC' qualifier = 'SHPCON'    process_area = 'SUPPLY' )
      ( source_type = 'IDOC' qualifier = 'SHPORD'    process_area = 'SUPPLY' )
      ( source_type = 'IDOC' qualifier = 'WMMBXY'    process_area = 'SUPPLY' )
      ( source_type = 'IDOC' qualifier = 'PAYEXT'    process_area = 'FINANCE' )
      ( source_type = 'IDOC' qualifier = 'FINSTA'    process_area = 'FINANCE' )
      ( source_type = 'IDOC' qualifier = 'ACC_DOCUMENT' process_area = 'FINANCE' )
      ( source_type = 'IDOC' qualifier = 'MATMAS'    process_area = 'MASTERDATA' )
      ( source_type = 'IDOC' qualifier = 'DEBMAS'    process_area = 'MASTERDATA' )
      ( source_type = 'IDOC' qualifier = 'CREMAS'    process_area = 'MASTERDATA' )
      ( source_type = 'IDOC' qualifier = 'CLFMAS'    process_area = 'MASTERDATA' )
      ( source_type = 'IDOC' qualifier = 'BOMMAT'    process_area = 'MASTERDATA' ) ).
  ENDMETHOD.

ENDCLASS.
