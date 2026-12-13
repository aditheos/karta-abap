@EndUserText.label: 'Karta: Damage Code Mapping'
@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
define view entity /ADIT/I_KDamageCode
  as select from /ADIT/KDMG
  association to parent /ADIT/I_KDamageCode_S as _DamageCodeAll on $projection.SingletonID = _DamageCodeAll.SingletonID
{
  key KARTA_CODE as KartaCode,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KDmgCodeGroupVH', element: 'CodeGroup' } } ]
  CODE_GROUP as CodeGroup,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KDmgCodeVH', element: 'Code' },
                                        additionalBinding: [ { localElement: 'CodeGroup', element: 'CodeGroup', usage: #FILTER_AND_RESULT } ] } ]
  DAMAGE_CODE as DamageCode,
  @Semantics.systemDateTime.lastChangedAt: true
  LAST_CHANGED_AT as LastChangedAt,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  @Consumption.hidden: true
  LOCAL_LAST_CHANGED_AT as LocalLastChangedAt,
  @Consumption.hidden: true
  1 as SingletonID,
  _DamageCodeAll
}
