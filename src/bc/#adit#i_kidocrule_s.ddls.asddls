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
  composition [0..*] of /ADIT/I_KIDocRule as _IDocRule
{
  @UI.facet: [ {
    id: 'Transport',
    purpose: #STANDARD,
    type: #IDENTIFICATION_REFERENCE,
    label: 'Transport',
    position: 1
  }, {
    id: '/ADIT/I_KIDocRule', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: IDoc Selection Rules', 
    position: 2 , 
    targetElement: '_IDocRule'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _IDocRule,
  @UI.hidden: true
  max( /ADIT/KIDOCF.LAST_CHANGED_AT ) as LastChangedAtMax,
  @EndUserText.label: 'Transport Request'
  @UI.identification: [
    { position: 1 },
    { type: #FOR_ACTION, dataAction: 'SelectCustomizingTransptReq', label: 'Select Transport' }
  ]
  cast( '' as SXCO_TRANSPORT) as TransportRequestID
}
where I_Language.Language = $session.system_language
