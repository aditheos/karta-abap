@EndUserText.label: 'Karta: IDoc Direction Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'Direction'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #META }
define view entity /ADIT/I_KIdocDirectionVH
  as select from dd07l as v
    left outer to one join dd07t as t on  t.domname    = v.domname
                                      and t.domvalue_l = v.domvalue_l
                                      and t.as4local   = v.as4local
                                      and t.as4vers    = v.as4vers
                                      and t.ddlanguage = $session.system_language
{
      @ObjectModel.text.element: [ 'DirectionText' ]
      @EndUserText.label: 'Direction'
  key cast( v.domvalue_l as edi_direct ) as Direction,
      @Semantics.text: true
      @EndUserText.label: 'Description'
      cast( t.ddtext as abap.char( 60 ) ) as DirectionText
}
where v.domname  = 'EDI_DIRECT'
  and v.as4local = 'A'
  and v.as4vers  = '0000'
union select distinct from dd07l as v
{
  key cast( '*' as edi_direct )          as Direction,
      cast( 'Any' as abap.char( 60 ) )  as DirectionText
}
where v.domname  = 'EDI_DIRECT'
  and v.as4local = 'A'
