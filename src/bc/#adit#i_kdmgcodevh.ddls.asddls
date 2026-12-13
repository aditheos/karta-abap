@EndUserText.label: 'Karta: Damage Code Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'Code'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KDmgCodeVH
  as select from qpcd
    left outer to one join qpct on  qpct.katalogart = qpcd.katalogart
                                and qpct.codegruppe = qpcd.codegruppe
                                and qpct.code       = qpcd.code
                                and qpct.version    = qpcd.version
                                and qpct.sprache    = $session.system_language
{
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Code Group'
  key qpcd.codegruppe as CodeGroup,
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'CodeText' ]
      @EndUserText.label: 'Code'
  key qpcd.code       as Code,
      @UI.hidden: true
  key qpcd.version    as CodeVersion,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Description'
      qpct.kurztext   as CodeText
}
where qpcd.katalogart = 'C'
  and qpcd.inaktiv    = ' '
  and qpcd.geloescht  = ' '
