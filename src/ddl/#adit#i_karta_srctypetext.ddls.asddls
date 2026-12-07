@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: source type text'
@ObjectModel.dataCategory: #TEXT
@ObjectModel.representativeKey: 'SourceType'
define view entity /ADIT/I_KARTA_SRCTYPETEXT
  as select from /adit/ksrct
{
  key source_type as SourceType,
      @Semantics.language: true
  key langu       as Language,
      @Semantics.text: true
      text        as SourceTypeText
}
