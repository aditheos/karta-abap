@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'Karta recommendation'
define root view entity /ADIT/R_KARTAREC
  as select from /adit/krec
  // One text source per code category (no shared code table)
  association [0..*] to /ADIT/I_KARTA_SRCTYPETEXT  as _SourceTypeText  on _SourceTypeText.SourceType = $projection.SourceType
  association [0..*] to /ADIT/I_KARTA_PROCAREATEXT as _ProcessAreaText on _ProcessAreaText.ProcessArea = $projection.ProcessArea
  association [0..*] to /ADIT/I_KARTA_OBJTYPETEXT  as _ObjectTypeText  on _ObjectTypeText.ObjectType = $projection.ObjectType
  association [0..*] to /ADIT/I_KARTA_CAUSETEXT    as _CauseText       on _CauseText.RootCauseClass = $projection.RootCauseClass
  association [0..*] to /ADIT/I_KARTA_CONFTEXT     as _ConfidenceText  on _ConfidenceText.Confidence = $projection.Confidence
  association [0..*] to /ADIT/I_KARTA_STATUSTEXT   as _StatusText      on _StatusText.Status = $projection.Status
  association [0..*] to /ADIT/I_KARTA_DESTTEXT     as _DestinationText on _DestinationText.Destination = $projection.Destination
  association [0..1] to /ADIT/I_KARTA_TICKETTYPEVH as _TicketType      on _TicketType.TicketType = $projection.TicketType
  association [0..1] to /ADIT/I_KARTA_RECOBJTEXT   as _ObjectText      on _ObjectText.RecommendationId = $projection.RecommendationId
{
  key rec_id             as RecommendationId,
      exception_id       as ExceptionId,
      external_ref       as ExternalRef,
      source_type        as SourceType,
      _SourceTypeText[1: Language = $session.system_language].SourceTypeText as SourceTypeText,
      // Business process area, derived by SAP; checked by authorisation object /ADIT/KREC (ADR-011)
      process_area       as ProcessArea,
      _ProcessAreaText[1: Language = $session.system_language].ProcessAreaText as ProcessAreaText,
      object_type        as ObjectType,
      _ObjectTypeText[1: Language = $session.system_language].ObjectTypeText as ObjectTypeText,
      object_key         as ObjectKey,
      _ObjectText.ObjectText as ObjectText,
      fix_id             as FixId,
      fix_descr          as FixDescription,
      destination        as Destination,
      _DestinationText[1: Language = $session.system_language].DestinationText as DestinationText,
      fix_params         as FixParameters,
      root_cause_class   as RootCauseClass,
      _CauseText[1: Language = $session.system_language].RootCauseClassText as RootCauseClassText,
      confidence         as Confidence,
      _ConfidenceText[1: Language = $session.system_language].ConfidenceText as ConfidenceText,
      root_cause         as RootCause,
      justification      as Justification,
      status             as Status,
      _StatusText[1: Language = $session.system_language].StatusText as StatusText,
      case status
        when 'EXECUTED'   then 3
        when 'HANDED_OFF' then 3
        when 'CONFIRMED'  then 3
        when 'RUNNING'    then 2
        when 'FAILED'     then 1
        else 0
      end                as StatusCriticality,
      ack_sent           as AckSent,
      outcome_sent       as OutcomeSent,
      sap_document       as SapDocument,
      result_msg         as ResultMessage,
      ticket_type        as TicketType,
      _TicketType.TicketTypeText as TicketTypeText,
      ticket_ref         as TicketRef,
      processed_by       as ProcessedBy,
      processed_at       as ProcessedAt,
      created_at         as CreatedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged
}
