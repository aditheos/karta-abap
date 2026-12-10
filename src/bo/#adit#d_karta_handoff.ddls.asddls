@EndUserText.label: 'Karta: hand a fix off to another team'
define abstract entity /ADIT/D_KARTA_HANDOFF
{
  @EndUserText.label: 'Ticket type'
  @Consumption.valueHelpDefinition: [{ entity: { name: '/ADIT/I_KARTA_TICKETTYPEVH', element: 'TicketType' } }]
  TicketType : /adit/k_ticket_type;
  @EndUserText.label: 'Ticket number'
  TicketRef  : /adit/k_ticket_ref;
  @EndUserText.label: 'Note'
  Note       : /adit/k_result_msg;
}
