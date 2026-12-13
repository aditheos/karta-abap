@EndUserText.label: 'Karta: Application Log Object Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'LogObject'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #M, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KLogObjectVH
  as select from balobj as o
    left outer to one join balobjt as t on  t.object = o.object
                                        and t.spras  = $session.system_language
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'LogObjectText' ]
      @EndUserText.label: 'Log Object'
  key o.object as LogObject,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Description'
      t.objtxt as LogObjectText
}
