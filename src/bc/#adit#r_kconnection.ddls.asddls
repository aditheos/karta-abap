@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
@ObjectModel.sapObjectNodeType.name: '/ADIT/KCONNECTION'
@EndUserText.label: 'Karta: Connection Settings'
define root view entity /ADIT/R_KConnection
  as select from /ADIT/KCFG as ConnectionSetting
{
  key cfg_id as CfgID,
  rfc_dest as RfcDest,
  system_id as SystemID,
  poll_minutes as PollMinutes,
  is_active as IsActive,
  notif_type as NotifType,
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
