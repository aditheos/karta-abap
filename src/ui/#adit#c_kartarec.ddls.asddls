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
      // Search: numbers and references almost exact (0.9), texts fuzzy (0.8); without a
      // threshold the search only found complete values in the right case
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.9
      ExternalRef,
      @Consumption.valueHelpDefinition: [{ entity: { name: '/ADIT/I_KSourceTypeVH', element: 'SourceType' } }]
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
      @Search.fuzzinessThreshold: 0.9
      @ObjectModel.text.element: [ 'ObjectText' ]
      ObjectKey,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      ObjectText,
      @Consumption.valueHelpDefinition: [{ entity: { name: '/ADIT/I_KARTA_FIXVH', element: 'FixId' } }]
      @ObjectModel.text.element: [ 'FixDescription' ]
      FixId,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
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
      @Consumption.valueHelpDefinition: [{ entity: { name: '/ADIT/I_KARTA_STATUSVH', element: 'Status' } }]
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
      @Search.fuzzinessThreshold: 0.9
      TicketRef,
      @Consumption.valueHelpDefinition: [{ entity: { name: '/ADIT/I_KARTA_PROCESSORVH', element: 'ProcessedBy' } }]
      ProcessedBy,
      ProcessedAt,
      CreatedAt,
      LocalLastChanged,
      LastChanged
}
