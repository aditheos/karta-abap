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
  association [0..*] to I_ABAPTransportRequestText as _ABAPTransportRequestText on $projection.TransportRequestID = _ABAPTransportRequestText.TransportRequestID
  composition [0..*] of /ADIT/I_KDamageCode as _DamageCode
{
  @UI.facet: [ {
    id: '/ADIT/I_KDamageCode', 
    purpose: #STANDARD, 
    type: #LINEITEM_REFERENCE, 
    label: 'Karta: Damage Code Mapping', 
    position: 1 , 
    targetElement: '_DamageCode'
  } ]
  @UI.lineItem: [ {
    position: 1 
  } ]
  key 1 as SingletonID,
  _DamageCode,
  @UI.hidden: true
  max( /ADIT/KDMG.LAST_CHANGED_AT ) as LastChangedAtMax,
  @ObjectModel.text.association: '_ABAPTransportRequestText'
  cast( '' as SXCO_TRANSPORT) as TransportRequestID,
  _ABAPTransportRequestText
}
where I_Language.Language = $session.system_language
