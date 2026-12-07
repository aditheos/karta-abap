@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: diagnosis confidence text'
@ObjectModel.dataCategory: #TEXT
@ObjectModel.representativeKey: 'Confidence'
define view entity /ADIT/I_KARTA_CONFTEXT
  as select from dd07t
{
  key cast( domvalue_l as /adit/k_confidence ) as Confidence,
      @Semantics.language: true
  key ddlanguage                              as Language,
      @Semantics.text: true
      ddtext                                  as ConfidenceText
}
where domname  = '/ADIT/K_CONFIDENCE'
  and as4local = 'A'
  and as4vers  = '0000'
