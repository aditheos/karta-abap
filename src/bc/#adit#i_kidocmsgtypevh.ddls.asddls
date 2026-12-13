@EndUserText.label: 'Karta: IDoc Message Type Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.representativeKey: 'MessageType'
@ObjectModel.usageType: { serviceQuality: #A, sizeCategory: #M, dataClass: #CUSTOMIZING }
@Search.searchable: true
define view entity /ADIT/I_KIdocMsgTypeVH
  as select from edmsg as m
    left outer to one join edimsgt as t on  t.mestyp = m.msgtyp
                                        and t.langua = $session.system_language
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'MessageTypeText' ]
      @EndUserText.label: 'Message Type'
  key m.msgtyp as MessageType,
      @Semantics.text: true
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @EndUserText.label: 'Description'
      t.descrp as MessageTypeText
}
