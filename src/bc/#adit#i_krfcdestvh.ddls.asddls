@EndUserText.label: 'Karta: HTTP Destination Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'RfcDest'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #M, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KRfcDestVH
  as select from rfcdes as d
    left outer to one join rfcdoc as t on  t.rfcdest = d.rfcdest
                                       and t.rfclang = $session.system_language
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'RfcDestText' ]
      @EndUserText.label: 'Destination'
  key d.rfcdest as RfcDest,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Description'
      t.rfcdoc1 as RfcDestText
}
where d.rfctype = 'G'
