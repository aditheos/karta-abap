@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Karta: root cause class text'
@ObjectModel.dataCategory: #TEXT
@ObjectModel.representativeKey: 'RootCauseClass'
define view entity /ADIT/I_KARTA_CAUSETEXT
  as select from /adit/kcauset
{
  key root_cause_class as RootCauseClass,
      @Semantics.language: true
  key langu            as Language,
      @Semantics.text: true
      text             as RootCauseClassText
}
