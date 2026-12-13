@EndUserText.label: 'Karta: Include/Exclude Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'InclExcl'
@ObjectModel.resultSet.sizeCategory: #XS
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #META }
define view entity /ADIT/I_KInclExclVH
  as select from dd07l as v
    left outer to one join dd07t as t on  t.domname    = v.domname
                                      and t.domvalue_l = v.domvalue_l
                                      and t.as4local   = v.as4local
                                      and t.as4vers    = v.as4vers
                                      and t.ddlanguage = $session.system_language
{
      @ObjectModel.text.element: [ 'InclExclText' ]
      @EndUserText.label: 'Include/Exclude'
  key cast( v.domvalue_l as /adit/k_incl_excl ) as InclExcl,
      @Semantics.text: true
      @EndUserText.label: 'Description'
      t.ddtext                                  as InclExclText
}
where v.domname  = '/ADIT/K_INCL_EXCL'
  and v.as4local = 'A'
  and v.as4vers  = '0000'
