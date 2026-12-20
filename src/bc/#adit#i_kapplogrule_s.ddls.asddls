@EndUserText.label: 'Karta: Application Log Selection Rules S'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.semanticKey: [ 'SingletonID' ]
@UI: {
  headerInfo: {
    typeName: 'AppLogRuleAll'
  }
}
define root view entity /ADIT/I_KAppLogRule_S
  as select from I_Language
    left outer join /ADIT/KBALF on 0 = 0
  composition [0..*] of /ADIT/I_KAppLogRule as _AppLogRule
{
  @UI.facet: [ {
    id: 'Transport',
    purpose: #STANDARD,
    type: #IDENTIFICATION_REFERENCE,
    label: 'Transport',
    position: 1
  }, {
    id: '/ADIT/I_KAppLogRule', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: Application Log Selection Rules', 
    position: 2 , 
    targetElement: '_AppLogRule'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _AppLogRule,
  @UI.hidden: true
  max( /ADIT/KBALF.LAST_CHANGED_AT ) as LastChangedAtMax,
  @EndUserText.label: 'Transport Request'
  @UI.identification: [
    { position: 1 },
    { type: #FOR_ACTION, dataAction: 'SelectCustomizingTransptReq', label: 'Select Transport' }
  ]
  cast( '' as SXCO_TRANSPORT) as TransportRequestID
}
where I_Language.Language = $session.system_language
