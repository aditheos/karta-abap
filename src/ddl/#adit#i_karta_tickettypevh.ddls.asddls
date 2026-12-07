@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: ticket types (value help)'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.representativeKey: 'TicketType'
define view entity /ADIT/I_KARTA_TICKETTYPEVH
  as select from dd07t
{
      @ObjectModel.text.element: [ 'TicketTypeText' ]
      @UI.textArrangement: #TEXT_ONLY
  key cast( domvalue_l as /adit/k_ticket_type ) as TicketType,
      @Semantics.text: true
      ddtext                                    as TicketTypeText
}
where
      domname    = '/ADIT/K_TICKET_TYPE'
  and as4local   = 'A'
  and ddlanguage = $session.system_language
