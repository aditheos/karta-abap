@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: SAP object type text'
@ObjectModel.dataCategory: #TEXT
@ObjectModel.representativeKey: 'ObjectType'
define view entity /ADIT/I_KARTA_OBJTYPETEXT
  as select from /adit/kobjt
{
  key object_type as ObjectType,
      @Semantics.language: true
  key langu       as Language,
      @Semantics.text: true
      text        as ObjectTypeText
}
