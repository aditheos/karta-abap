@EndUserText.label: 'Karta: Notification Type Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'NotifType'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KNotifTypeVH
  as select from tq80 as n
    left outer to one join tq80_t as t on  t.qmart = n.qmart
                                       and t.spras = $session.system_language
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'NotifTypeText' ]
      @EndUserText.label: 'Notification Type'
  key n.qmart  as NotifType,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Description'
      t.qmartx as NotifTypeText
}
