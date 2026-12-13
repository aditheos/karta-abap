@EndUserText.label: 'Karta: Application Log Selection Rules'
@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
define view entity /ADIT/I_KAppLogRule
  as select from /ADIT/KBALF
  association to parent /ADIT/I_KAppLogRule_S as _AppLogRuleAll on $projection.SingletonID = _AppLogRuleAll.SingletonID
{
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KLogObjectVH', element: 'LogObject' } } ]
  key OBJECT as Object,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KLogSubobjectVH', element: 'LogSubobject' },
                                        additionalBinding: [ { localElement: 'Object', element: 'LogObject', usage: #FILTER_AND_RESULT } ] } ]
  key SUBOBJECT as Subobject,
  key EXTNUMBER as Extnumber,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KInclExclVH', element: 'InclExcl' } } ]
  INCL_EXCL as InclExcl,
  @Semantics.systemDateTime.lastChangedAt: true
  LAST_CHANGED_AT as LastChangedAt,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  @Consumption.hidden: true
  LOCAL_LAST_CHANGED_AT as LocalLastChangedAt,
  @Consumption.hidden: true
  1 as SingletonID,
  _AppLogRuleAll
}
