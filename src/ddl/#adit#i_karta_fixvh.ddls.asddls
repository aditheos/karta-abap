@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: fixes that occurred (value help)'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.representativeKey: 'FixId'
// Fix IDs and texts come from Karta; there is no fix catalogue in SAP yet,
// so the list holds the fixes received so far. Fix names are not area-specific.
define view entity /ADIT/I_KARTA_FIXVH
  as select from /adit/krec
{
      @ObjectModel.text.element: [ 'FixDescription' ]
      @UI.textArrangement: #TEXT_ONLY
      @EndUserText.label: 'Fix'
  key fix_id         as FixId,
      @Semantics.text: true
      @EndUserText.label: 'Fix'
      max( fix_descr ) as FixDescription
}
where
  fix_id <> ''
group by
  fix_id
