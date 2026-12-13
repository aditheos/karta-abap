@EndUserText.label: 'Karta: Damage Code Group Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'CodeGroup'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #S, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KDmgCodeGroupVH
  as select from qpgr
    left outer to one join qpgt on  qpgt.katalogart = qpgr.katalogart
                                and qpgt.codegruppe = qpgr.codegruppe
                                and qpgt.sprache    = $session.system_language
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'CodeGroupText' ]
      @EndUserText.label: 'Code Group'
  key qpgr.codegruppe as CodeGroup,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Description'
      qpgt.kurztext   as CodeGroupText
}
where qpgr.katalogart = 'C'
  and qpgr.inaktiv    = ' '
