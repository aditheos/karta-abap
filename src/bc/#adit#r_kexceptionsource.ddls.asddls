@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
@ObjectModel.sapObjectNodeType.name: '/ADIT/KEXCSOURCE'
@EndUserText.label: 'Karta: Exception Sources'
define root view entity /ADIT/R_KExceptionSource
  as select from /ADIT/KEXTR as ExceptionSource
{
  key source_type as SourceType,
  class_name as ClassName,
  is_active as IsActive,
  lookback_days as LookbackDays,
  min_age as MinAge,
  max_per_run as MaxPerRun,
  @Semantics.user.createdBy: true
  created_by as CreatedBy,
  @Semantics.systemDateTime.createdAt: true
  created_at as CreatedAt,
  @Semantics.user.lastChangedBy: true
  last_changed_by as LastChangedBy,
  @Semantics.systemDateTime.lastChangedAt: true
  last_changed_at as LastChangedAt,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  local_last_changed_at as LocalLastChangedAt
}
