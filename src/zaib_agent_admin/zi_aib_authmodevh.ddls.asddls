@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Sign-In'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_AuthModeVH
  as select from I_Language
{
      @EndUserText.label: 'Sign-In'
      @ObjectModel.text.element: ['AuthModeName']
  key cast( 'K' as abap.char( 1 ) ) as AuthMode,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'API-Schlüssel dieser Verbindung' else 'API key of this connection' end as abap.char( 40 ) ) as AuthModeName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'D' as abap.char( 1 ) ) as AuthMode,
      cast( case Language when 'D' then 'Anmeldung über die Destination' else 'The destination signs in' end as abap.char( 40 ) ) as AuthModeName
}
where
  Language = $session.system_language
