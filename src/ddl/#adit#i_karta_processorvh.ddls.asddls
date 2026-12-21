@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'Karta: users who processed (value help)'
@ObjectModel.representativeKey: 'ProcessedBy'
@Search.searchable: true
// Area and source stay in the view so the access control can limit the list to the
// user's own areas (ADR-011). A user who worked in two visible areas appears twice.
define view entity /ADIT/I_KARTA_PROCESSORVH
  as select from /adit/krec
{
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Processed by'
  key processed_by as ProcessedBy,
      @EndUserText.label: 'Area'
  key process_area as ProcessArea,
      @UI.hidden: true
  key source_type  as SourceType
}
where
  processed_by <> ''
group by
  processed_by,
  process_area,
  source_type
