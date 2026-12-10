@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: business process area text'
@ObjectModel.dataCategory: #TEXT
@ObjectModel.representativeKey: 'ProcessArea'
define view entity /ADIT/I_KARTA_PROCAREATEXT
  as select from dd07t
{
  key cast( domvalue_l as /adit/k_process_area ) as ProcessArea,
      @Semantics.language: true
  key ddlanguage                                 as Language,
      @Semantics.text: true
      ddtext                                     as ProcessAreaText
}
where domname  = '/ADIT/K_PROCESS_AREA'
  and as4local = 'A'
  and as4vers  = '0000'
