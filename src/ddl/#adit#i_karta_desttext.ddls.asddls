@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: fix destination text'
@ObjectModel.dataCategory: #TEXT
@ObjectModel.representativeKey: 'Destination'
define view entity /ADIT/I_KARTA_DESTTEXT
  as select from dd07t
{
  key cast( domvalue_l as /adit/k_destination ) as Destination,
      @Semantics.language: true
  key ddlanguage                               as Language,
      @Semantics.text: true
      ddtext                                   as DestinationText
}
where domname  = '/ADIT/K_DESTINATION'
  and as4local = 'A'
  and as4vers  = '0000'
