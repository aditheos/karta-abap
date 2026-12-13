@Metadata.allowExtensions: true
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'Karta: Exception Sources'
@ObjectModel.sapObjectNodeType.name: '/ADIT/KEXCSOURCE'
@AccessControl.authorizationCheck: #MANDATORY
define root view entity /ADIT/C_KExceptionSource
  provider contract transactional_query
  as projection on /ADIT/R_KExceptionSource
{
  @EndUserText.label: 'Exception Source'
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KSourceTypeVH', element: 'SourceType' } } ]
  key SourceType,
  @EndUserText.label: 'Extractor Class'
  ClassName,
  @EndUserText.label: 'Active'
  IsActive,
  @EndUserText.label: 'Look-back Days'
  LookbackDays,
  @EndUserText.label: 'Minimum Age (minutes)'
  MinAge,
  @EndUserText.label: 'Max per Run'
  MaxPerRun,
  @Semantics.user.createdBy: true
  @EndUserText.label: 'Created By'
  CreatedBy,
  @Semantics.systemDateTime.createdAt: true
  @EndUserText.label: 'Created On'
  CreatedAt,
  @Semantics.user.lastChangedBy: true
  @EndUserText.label: 'Changed By'
  LastChangedBy,
  @Semantics.systemDateTime.lastChangedAt: true
  @EndUserText.label: 'Changed On'
  LastChangedAt,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  @Consumption.hidden: true
  LocalLastChangedAt
}
