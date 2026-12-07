@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: description of the SAP object'
// One row per recommendation whose object has a description in SAP (equipment for now)
define view entity /ADIT/I_KARTA_RECOBJTEXT
  as select from /adit/krec      as Rec
    inner join   I_EquipmentText as EquiText on  EquiText.Equipment = cast( lpad( Rec.object_key, 18, '0' ) as equnr preserving type )
                                             and EquiText.Language  = $session.system_language
{
  key Rec.rec_id             as RecommendationId,
      EquiText.EquipmentName as ObjectText
}
where Rec.object_type = 'EQUI'
