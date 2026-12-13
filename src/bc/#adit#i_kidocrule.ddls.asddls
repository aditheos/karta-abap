@EndUserText.label: 'Karta: IDoc Selection Rules'
@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
define view entity /ADIT/I_KIDocRule
  as select from /ADIT/KIDOCF
  association to parent /ADIT/I_KIDocRule_S as _IDocRuleAll on $projection.SingletonID = _IDocRuleAll.SingletonID
{
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KIdocDirectionVH', element: 'Direction' } } ]
  key DIRECT as Direct,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KIdocMsgTypeVH', element: 'MessageType' } } ]
  key MESTYP as Mestyp,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KIdocPartnerTypeVH', element: 'PartnerType' } } ]
  key PARTNER_TYPE as PartnerType,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KIdocPartnerVH', element: 'Partner' },
                                        additionalBinding: [ { localElement: 'PartnerType', element: 'PartnerType', usage: #FILTER_AND_RESULT } ] } ]
  key PARTNER as Partner,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KIdocStatusVH', element: 'Status' } } ]
  key STATUS as Status,
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KInclExclVH', element: 'InclExcl' } } ]
  INCL_EXCL as InclExcl,
  @Semantics.systemDateTime.lastChangedAt: true
  LAST_CHANGED_AT as LastChangedAt,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  @Consumption.hidden: true
  LOCAL_LAST_CHANGED_AT as LocalLastChangedAt,
  @Consumption.hidden: true
  1 as SingletonID,
  _IDocRuleAll
}
