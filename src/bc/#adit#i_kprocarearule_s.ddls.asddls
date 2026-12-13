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
  association [0..*] to I_ABAPTransportRequestText as _ABAPTransportRequestText on $projection.TransportRequestID = _ABAPTransportRequestText.TransportRequestID
  composition [0..*] of /ADIT/I_KProcAreaRule as _ProcessAreaRule
{
  @UI.facet: [ {
    id: '/ADIT/I_KProcAreaRule', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: Process Area Rules', 
    position: 1 , 
    targetElement: '_ProcessAreaRule'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _ProcessAreaRule,
  @UI.hidden: true
  max( /ADIT/KPAMAP.LAST_CHANGED_AT ) as LastChangedAtMax,
  @ObjectModel.text.association: '_ABAPTransportRequestText'
  cast( '' as SXCO_TRANSPORT) as TransportRequestID,
  _ABAPTransportRequestText
}
where I_Language.Language = $session.system_language
