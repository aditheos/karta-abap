@EndUserText.label: 'Karta: Damage Code Mapping Singleton'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.semanticKey: [ 'SingletonID' ]
@UI: {
  headerInfo: {
    typeName: 'DamageCodeAll'
  }
}
define root view entity /ADIT/I_KDamageCode_S
  as select from I_Language
    left outer join /ADIT/KDMG on 0 = 0
  composition [0..*] of /ADIT/I_KDamageCode as _DamageCode
{
  @UI.facet: [ {
    id: 'Transport',
    purpose: #STANDARD,
    type: #IDENTIFICATION_REFERENCE,
    label: 'Transport',
    position: 1
  }, {
    id: '/ADIT/I_KDamageCode', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: Damage Code Mapping', 
    position: 2 , 
    targetElement: '_DamageCode'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _DamageCode,
  @UI.hidden: true
  max( /ADIT/KDMG.LAST_CHANGED_AT ) as LastChangedAtMax,
  @EndUserText.label: 'Transport Request'
  @UI.identification: [
    { position: 1 },
    { type: #FOR_ACTION, dataAction: 'SelectCustomizingTransptReq', label: 'Select Transport' }
  ]
  cast( '' as SXCO_TRANSPORT) as TransportRequestID
}
where I_Language.Language = $session.system_language
