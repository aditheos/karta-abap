@EndUserText.label: 'Karta: Process Area Rules'
@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
define view entity /ADIT/I_KProcAreaRule
  as select from /ADIT/KPAMAP
  association to parent /ADIT/I_KProcAreaRule_S as _ProcessAreaRuleAll on $projection.SingletonID = _ProcessAreaRuleAll.SingletonID
{
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KSourceTypeVH', element: 'SourceType' } } ]
  key SOURCE_TYPE as SourceType,
  key QUALIFIER as Qualifier,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KProcAreaVH', element: 'ProcessArea' } } ]
  PROCESS_AREA as ProcessArea,
  @Semantics.systemDateTime.lastChangedAt: true
  LAST_CHANGED_AT as LastChangedAt,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  @Consumption.hidden: true
  LOCAL_LAST_CHANGED_AT as LocalLastChangedAt,
  @Consumption.hidden: true
  1 as SingletonID,
  _ProcessAreaRuleAll
}
