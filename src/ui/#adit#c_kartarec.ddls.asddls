@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'Karta recommendations'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity /ADIT/C_KARTAREC
  provider contract transactional_query
  as projection on /ADIT/R_KARTAREC
{
  key RecommendationId,
      ExceptionId,
      @Search.defaultSearchElement: true
      ExternalRef,
      @ObjectModel.text.element: [ 'SourceTypeText' ]
      SourceType,
      SourceTypeText,
      @Consumption.valueHelpDefinition: [{ entity: { name: '/ADIT/I_KARTA_PROCAREATEXT', element: 'ProcessArea' } }]
      @ObjectModel.text.element: [ 'ProcessAreaText' ]
      ProcessArea,
      ProcessAreaText,
      @ObjectModel.text.element: [ 'ObjectTypeText' ]
      ObjectType,
      ObjectTypeText,
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'ObjectText' ]
      ObjectKey,
      @Search.defaultSearchElement: true
      ObjectText,
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'FixDescription' ]
      FixId,
      FixDescription,
      @ObjectModel.text.element: [ 'DestinationText' ]
      Destination,
      DestinationText,
      FixParameters,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:/ADIT/CL_KARTA_PARAM_TEXT'
      @EndUserText.label: 'Parameters'
      virtual FixParametersText : abap.string(0),
      @ObjectModel.text.element: [ 'RootCauseClassText' ]
      RootCauseClass,
      RootCauseClassText,
      @ObjectModel.text.element: [ 'ConfidenceText' ]
      Confidence,
      ConfidenceText,
      RootCause,
      Justification,
      @ObjectModel.text.element: [ 'StatusText' ]
      Status,
      StatusText,
      StatusCriticality,
      AckSent,
      OutcomeSent,
      SapDocument,
      ResultMessage,
      @Consumption.valueHelpDefinition: [{ entity: { name: '/ADIT/I_KARTA_TICKETTYPEVH', element: 'TicketType' } }]
      @ObjectModel.text.element: [ 'TicketTypeText' ]
      TicketType,
      TicketTypeText,
      @Search.defaultSearchElement: true
      TicketRef,
      ProcessedBy,
      ProcessedAt,
      CreatedAt,
      LocalLastChanged,
      LastChanged
}
