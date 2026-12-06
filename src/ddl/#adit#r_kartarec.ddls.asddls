@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta recommendation'
define root view entity /ADIT/R_KARTAREC
  as select from /adit/krec
{
  key rec_id             as RecommendationId,
      exception_id       as ExceptionId,
      external_ref       as ExternalRef,
      source_type        as SourceType,
      object_type        as ObjectType,
      object_key         as ObjectKey,
      fix_id             as FixId,
      fix_descr          as FixDescription,
      fix_params         as FixParameters,
      root_cause_class   as RootCauseClass,
      confidence         as Confidence,
      root_cause         as RootCause,
      justification      as Justification,
      status             as Status,
      case status
        when 'EXECUTED' then 3
        when 'RUNNING'  then 2
        when 'FAILED'   then 1
        else 0
      end                as StatusCriticality,
      ack_sent           as AckSent,
      outcome_sent       as OutcomeSent,
      sap_document       as SapDocument,
      result_msg         as ResultMessage,
      processed_by       as ProcessedBy,
      processed_at       as ProcessedAt,
      created_at         as CreatedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged
}
