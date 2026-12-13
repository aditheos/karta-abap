@EndUserText.label: 'Karta: Application Log Subobject Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'LogSubobject'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #M, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KLogSubobjectVH
  as select from balsub as s
    left outer to one join balsubt as t on  t.object    = s.object
                                        and t.subobject = s.subobject
                                        and t.spras     = $session.system_language
{
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Log Object'
  key s.object    as LogObject,
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'LogSubobjectText' ]
      @EndUserText.label: 'Subobject'
  key s.subobject as LogSubobject,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Description'
      t.subobjtxt as LogSubobjectText
}
