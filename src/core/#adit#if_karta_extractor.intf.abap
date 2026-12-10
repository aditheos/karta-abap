"! <p class="shorttext synchronized">Karta: finds exceptions of one source type</p>
"! One implementation per source type, registered in /ADIT/KEXTR. The push step
"! (/ADIT/CL_KARTA_PUSH) creates the class by name, so CORE never depends on an
"! extractor package. Classic-ABAP extractors live in /ADIT/KARTA_EXT; an ABAP Cloud
"! variant would register other classes for the same interface.
"! An extractor only reads. It returns candidates; the push step drops those already
"! sent (/ADIT/KPUSH), applies the per-run maximum and sends the rest.
INTERFACE /adit/if_karta_extractor
  PUBLIC.

  "! @parameter is_settings   | Registry row: source type, look-back, minimum age
  "! @parameter rt_exceptions | Candidates; external_ref must be stable (contract rule 1),
  "!                            payload and evidence always bound
  METHODS extract
    IMPORTING is_settings          TYPE /adit/kextr
    RETURNING VALUE(rt_exceptions) TYPE /adit/cl_karta_client=>tt_pushed_exception
    RAISING   /adit/cx_karta.

ENDINTERFACE.
