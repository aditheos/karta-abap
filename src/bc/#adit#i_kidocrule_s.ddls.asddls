@EndUserText.label: 'Karta: IDoc Selection Rules Singleton'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.semanticKey: [ 'SingletonID' ]
@UI: {
  headerInfo: {
    typeName: 'IDocRuleAll'
  }
}
define root view entity /ADIT/I_KIDocRule_S
  as select from I_Language
    left outer join /ADIT/KIDOCF on 0 = 0
  association [0..*] to I_ABAPTransportRequestText as _ABAPTransportRequestText on $projection.TransportRequestID = _ABAPTransportRequestText.TransportRequestID
  composition [0..*] of /ADIT/I_KIDocRule as _IDocRule
{
  @UI.facet: [ {
    id: '/ADIT/I_KIDocRule', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: IDoc Selection Rules', 
    position: 1 , 
    targetElement: '_IDocRule'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _IDocRule,
  @UI.hidden: true
  max( /ADIT/KIDOCF.LAST_CHANGED_AT ) as LastChangedAtMax,
  @ObjectModel.text.association: '_ABAPTransportRequestText'
  cast( '' as SXCO_TRANSPORT) as TransportRequestID,
  _ABAPTransportRequestText
}
where I_Language.Language = $session.system_language
