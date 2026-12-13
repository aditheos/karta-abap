@EndUserText.label: 'Karta: IDoc Partner Type Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'PartnerType'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #CUSTOMIZING }
define view entity /ADIT/I_KIdocPartnerTypeVH
  as select from tedst
{
      @ObjectModel.text.element: [ 'PartnerTypeText' ]
      @EndUserText.label: 'Partner Type'
  key rcvprt                        as PartnerType,
      @Semantics.text: true
      @EndUserText.label: 'Description'
      cast( '' as abap.char( 20 ) ) as PartnerTypeText
}
union select distinct from tedst
{
  key cast( '*' as edi_pvrcvt )         as PartnerType,
      cast( 'Any' as abap.char( 20 ) ) as PartnerTypeText
}
