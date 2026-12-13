@EndUserText.label: 'Karta: IDoc Status Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'Status'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KIdocStatusVH
  as select from teds1 as s
    left outer to one join teds2 as t on  t.status = s.status
                                      and t.langua = $session.system_language
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'StatusText' ]
      @EndUserText.label: 'Status'
  key s.status as Status,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Description'
      t.descrp as StatusText
}
