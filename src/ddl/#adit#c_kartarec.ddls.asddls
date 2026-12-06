@AccessControl.authorizationCheck: #NOT_REQUIRED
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
      SourceType,
      ObjectType,
      @Search.defaultSearchElement: true
      ObjectKey,
      @Search.defaultSearchElement: true
      FixId,
      FixDescription,
      FixParameters,
      RootCauseClass,
      Confidence,
      RootCause,
      Justification,
      Status,
      StatusCriticality,
      AckSent,
      OutcomeSent,
      SapDocument,
      ResultMessage,
      ProcessedBy,
      ProcessedAt,
      CreatedAt,
      LocalLastChanged,
      LastChanged
}
