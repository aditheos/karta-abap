@EndUserText.label: 'Karta: IDoc Partner Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'Partner'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #M, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KIdocPartnerVH
  as select from edpp1
{
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Partner'
  key parnum as Partner,
      @EndUserText.label: 'Partner Type'
  key partyp as PartnerType
}
