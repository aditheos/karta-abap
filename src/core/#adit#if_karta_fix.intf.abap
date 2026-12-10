"! <p class="shorttext synchronized">Karta: carries out one kind of fix in SAP</p>
"! Used by /ADIT/CL_KARTA_FIX_RUN for fixes whose code lives outside CORE, e.g. classic
"! ABAP in /ADIT/KARTA_EXT (IDoc reprocessing). The runner creates the class by name, so
"! CORE never depends on that package. Runs in the person's own background process
"! (bgPF), so SAP's own authorisation checks apply; the implementation commits its change.
INTERFACE /adit/if_karta_fix
  PUBLIC.

  TYPES:
    BEGIN OF ty_result,
      ok       TYPE abap_boolean,
      document TYPE /adit/krec-sap_document,
      message  TYPE /adit/krec-result_msg,
    END OF ty_result.

  "! Check the preconditions again, carry out the fix, commit, and say what happened
  METHODS execute
    IMPORTING is_rec           TYPE /adit/krec
    RETURNING VALUE(rs_result) TYPE ty_result.

ENDINTERFACE.
