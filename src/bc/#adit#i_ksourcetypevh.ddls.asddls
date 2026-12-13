@EndUserText.label: 'Karta: Exception Source Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'SourceType'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #CUSTOMIZING }
define view entity /ADIT/I_KSourceTypeVH
  as select from /adit/ksrc as s
    left outer to one join /adit/ksrct as t on  t.source_type = s.source_type
                                            and t.langu       = $session.system_language
{
      @ObjectModel.text.element: [ 'SourceTypeText' ]
      @EndUserText.label: 'Exception Source'
  key s.source_type as SourceType,
      @Semantics.text: true
      @EndUserText.label: 'Description'
      t.text        as SourceTypeText
}
