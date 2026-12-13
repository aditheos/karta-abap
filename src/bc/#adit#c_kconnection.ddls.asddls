@Metadata.allowExtensions: true
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'Karta: Connection Settings'
@ObjectModel.sapObjectNodeType.name: '/ADIT/KCONNECTION'
@AccessControl.authorizationCheck: #MANDATORY
define root view entity /ADIT/C_KCONNECTION
  provider contract transactional_query
  as projection on /ADIT/R_KConnection
{
  @EndUserText.label: 'Connection ID'
  key CfgID,
  @EndUserText.label: 'Karta Destination (SM59)'
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KRfcDestVH', element: 'RfcDest' } } ]
  RfcDest,
  @EndUserText.label: 'System ID in Karta'
  SystemID,
  @EndUserText.label: 'Sync Interval (minutes)'
  PollMinutes,
  @EndUserText.label: 'Active'
  IsActive,
  @EndUserText.label: 'Notification Type for Fixes'
  @Consumption.valueHelpDefinition: [ { entity: { name: '/ADIT/I_KNotifTypeVH', element: 'NotifType' } } ]
  NotifType,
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
