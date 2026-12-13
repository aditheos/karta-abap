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
  association [0..*] to I_ABAPTransportRequestText as _ABAPTransportRequestText on $projection.TransportRequestID = _ABAPTransportRequestText.TransportRequestID
  composition [0..*] of /ADIT/I_KAppLogRule as _AppLogRule
{
  @UI.facet: [ {
    id: '/ADIT/I_KAppLogRule', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: Application Log Selection Rules', 
    position: 1 , 
    targetElement: '_AppLogRule'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _AppLogRule,
  @UI.hidden: true
  max( /ADIT/KBALF.LAST_CHANGED_AT ) as LastChangedAtMax,
  @ObjectModel.text.association: '_ABAPTransportRequestText'
  cast( '' as SXCO_TRANSPORT) as TransportRequestID,
  _ABAPTransportRequestText
}
where I_Language.Language = $session.system_language
