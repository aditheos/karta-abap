@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: recommendation status (value help)'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.representativeKey: 'Status'
// DD07T like the other code value helps. SAP's DDCDS_CUSTOMER_DOMAIN_VALUE_T only covers
// customer software components, so it would return nothing once Karta has its own (add-on)
define view entity /ADIT/I_KARTA_STATUSVH
  as select from dd07t
{
      @ObjectModel.text.element: [ 'StatusText' ]
      @UI.textArrangement: #TEXT_ONLY
      @EndUserText.label: 'Status'
  key cast( domvalue_l as /adit/k_rec_status ) as Status,
      @Semantics.text: true
      @EndUserText.label: 'Status'
      ddtext                                   as StatusText
}
where
      domname    = '/ADIT/K_REC_STATUS'
  and as4local   = 'A'
  and ddlanguage = $session.system_language
