@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: recommendation status text'
@ObjectModel.dataCategory: #TEXT
@ObjectModel.representativeKey: 'Status'
define view entity /ADIT/I_KARTA_STATUSTEXT
  as select from dd07t
{
  key cast( domvalue_l as /adit/k_rec_status ) as Status,
      @Semantics.language: true
  key ddlanguage                              as Language,
      @Semantics.text: true
      ddtext                                  as StatusText
}
where domname  = '/ADIT/K_REC_STATUS'
  and as4local = 'A'
  and as4vers  = '0000'
