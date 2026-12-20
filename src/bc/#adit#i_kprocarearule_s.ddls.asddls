@EndUserText.label: 'Karta: Process Area Rules Singleton'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.semanticKey: [ 'SingletonID' ]
@UI: {
  headerInfo: {
    typeName: 'ProcessAreaRuleAll'
  }
}
define root view entity /ADIT/I_KProcAreaRule_S
  as select from I_Language
    left outer join /ADIT/KPAMAP on 0 = 0
  composition [0..*] of /ADIT/I_KProcAreaRule as _ProcessAreaRule
{
  @UI.facet: [ {
    id: 'Transport',
    purpose: #STANDARD,
    type: #IDENTIFICATION_REFERENCE,
    label: 'Transport',
    position: 1
  }, {
    id: '/ADIT/I_KProcAreaRule', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: Process Area Rules', 
    position: 2 , 
    targetElement: '_ProcessAreaRule'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _ProcessAreaRule,
  @UI.hidden: true
  max( /ADIT/KPAMAP.LAST_CHANGED_AT ) as LastChangedAtMax,
  @EndUserText.label: 'Transport Request'
  @UI.identification: [
    { position: 1 },
    { type: #FOR_ACTION, dataAction: 'SelectCustomizingTransptReq', label: 'Select Transport' }
  ]
  cast( '' as SXCO_TRANSPORT) as TransportRequestID
}
where I_Language.Language = $session.system_language
