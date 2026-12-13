@EndUserText.label: 'Karta: Process Area Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'ProcessArea'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #CUSTOMIZING }
define view entity /ADIT/I_KProcAreaVH
  as select from dd07l as v
    left outer to one join dd07t as t on  t.domname    = v.domname
                                      and t.domvalue_l = v.domvalue_l
                                      and t.as4local   = v.as4local
                                      and t.as4vers    = v.as4vers
                                      and t.ddlanguage = $session.system_language
{
      @ObjectModel.text.element: [ 'ProcessAreaText' ]
      @EndUserText.label: 'Process Area'
  key cast( v.domvalue_l as /adit/k_process_area ) as ProcessArea,
      @Semantics.text: true
      @EndUserText.label: 'Description'
      t.ddtext                                     as ProcessAreaText
}
where v.domname  = '/ADIT/K_PROCESS_AREA'
  and v.as4local = 'A'
  and v.as4vers  = '0000'
