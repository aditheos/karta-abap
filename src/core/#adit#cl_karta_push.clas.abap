"! <p class="shorttext synchronized">Karta: send exceptions found by the extractors</p>
"! First step of the sync job. For each active source in /ADIT/KEXTR:
"! 1. Create the registered extractor (by class name) and let it find candidates.
"! 2. Drop candidates already sent (/ADIT/KPUSH), keep at most MAX_PER_RUN.
"! 3. Send them to Karta (POST /mode1/exceptions) and log each one in /ADIT/KPUSH.
"! A failing source is reported and skipped; the others still run.
CLASS /adit/cl_karta_push DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_result,
        found      TYPE i,
        sent       TYPE i,
        duplicates TYPE i,
        errors     TYPE string_table,
      END OF ty_result.

    "! Used when /ADIT/KEXTR-MAX_PER_RUN is empty
    CONSTANTS c_default_max TYPE i VALUE 100.
    "! Karta accepts up to 500 per call
    CONSTANTS c_chunk TYPE i VALUE 500.

    METHODS constructor
      IMPORTING io_client TYPE REF TO /adit/cl_karta_client.

    METHODS run
      RETURNING VALUE(rs_result) TYPE ty_result.

  PRIVATE SECTION.
    DATA mo_client TYPE REF TO /adit/cl_karta_client.

    METHODS push_source
      IMPORTING is_extr   TYPE /adit/kextr
      CHANGING  cs_result TYPE ty_result
      RAISING   /adit/cx_karta.

    METHODS drop_already_sent
      CHANGING ct_exceptions TYPE /adit/cl_karta_client=>tt_pushed_exception.

    METHODS send
      IMPORTING it_exceptions TYPE /adit/cl_karta_client=>tt_pushed_exception
      CHANGING  cs_result     TYPE ty_result
      RAISING   /adit/cx_karta.
ENDCLASS.


CLASS /adit/cl_karta_push IMPLEMENTATION.

  METHOD constructor.
    mo_client = io_client.
  ENDMETHOD.


  METHOD run.
    SELECT * FROM /adit/kextr
      WHERE is_active = @abap_true
      ORDER BY source_type
      INTO TABLE @DATA(lt_extr).

    LOOP AT lt_extr INTO DATA(ls_extr).
      TRY.
          push_source( EXPORTING is_extr   = ls_extr
                       CHANGING  cs_result = rs_result ).
        CATCH /adit/cx_karta INTO DATA(lx_karta).
          APPEND |{ ls_extr-source_type }: { lx_karta->get_text( ) }| TO rs_result-errors.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.


  METHOD push_source.
    DATA lo_extractor TYPE REF TO /adit/if_karta_extractor.

    TRY.
        CREATE OBJECT lo_extractor TYPE (is_extr-class_name).
      CATCH cx_sy_create_object_error.
        APPEND |{ is_extr-source_type }: extractor class { is_extr-class_name } not found| &&
               | or does not implement /ADIT/IF_KARTA_EXTRACTOR| TO cs_result-errors.
        RETURN.
    ENDTRY.

    DATA(lt_exceptions) = lo_extractor->extract( is_extr ).
    drop_already_sent( CHANGING ct_exceptions = lt_exceptions ).
    cs_result-found += lines( lt_exceptions ).

    DATA(lv_max) = COND i( WHEN is_extr-max_per_run > 0 THEN is_extr-max_per_run
                                                         ELSE c_default_max ).
    IF lines( lt_exceptions ) > lv_max.
      DELETE lt_exceptions FROM lv_max + 1.
    ENDIF.

    DATA lt_chunk TYPE /adit/cl_karta_client=>tt_pushed_exception.
    LOOP AT lt_exceptions INTO DATA(ls_exception).
      APPEND ls_exception TO lt_chunk.
      IF lines( lt_chunk ) = c_chunk.
        send( EXPORTING it_exceptions = lt_chunk
              CHANGING  cs_result     = cs_result ).
        CLEAR lt_chunk.
      ENDIF.
    ENDLOOP.
    IF lt_chunk IS NOT INITIAL.
      send( EXPORTING it_exceptions = lt_chunk
            CHANGING  cs_result     = cs_result ).
    ENDIF.
  ENDMETHOD.


  METHOD drop_already_sent.
    TYPES tt_ref TYPE STANDARD TABLE OF /adit/kpush-external_ref WITH EMPTY KEY.

    CHECK ct_exceptions IS NOT INITIAL.
    DATA(lt_refs) = VALUE tt_ref( FOR ls_exc IN ct_exceptions ( CONV #( ls_exc-external_ref ) ) ).
    SELECT external_ref FROM /adit/kpush
      FOR ALL ENTRIES IN @lt_refs
      WHERE external_ref = @lt_refs-table_line
      INTO TABLE @DATA(lt_sent).
    LOOP AT lt_sent INTO DATA(lv_sent).
      DELETE ct_exceptions WHERE external_ref = lv_sent.
    ENDLOOP.
  ENDMETHOD.


  METHOD send.
    DATA lv_now TYPE timestampl.

    DATA(lt_results) = mo_client->push_exceptions( VALUE #( exceptions = it_exceptions ) ).
    GET TIME STAMP FIELD lv_now.

    DATA lt_log TYPE STANDARD TABLE OF /adit/kpush WITH EMPTY KEY.
    LOOP AT lt_results INTO DATA(ls_res).
      DATA(ls_exc) = VALUE #( it_exceptions[ external_ref = ls_res-external_ref ] OPTIONAL ).
      APPEND VALUE #( external_ref = ls_res-external_ref
                      source_type  = ls_exc-source_type
                      object_key   = ls_exc-object_key
                      exception_id = ls_res-exception_id
                      pushed_at    = lv_now ) TO lt_log.
      IF ls_res-duplicate = abap_true.
        cs_result-duplicates += 1.
      ELSE.
        cs_result-sent += 1.
      ENDIF.
    ENDLOOP.
    " Karta keeps duplicates out itself; the log only saves the call next time
    MODIFY /adit/kpush FROM TABLE @lt_log.
    COMMIT WORK.
  ENDMETHOD.

ENDCLASS.
