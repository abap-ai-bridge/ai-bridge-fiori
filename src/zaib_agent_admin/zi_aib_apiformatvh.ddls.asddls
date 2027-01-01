@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Format'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_ApiFormatVH
  as select from I_Language
{
      @EndUserText.label: 'Format'
      @ObjectModel.text.element: ['ApiFormatName']
  key cast( 'A' as abap.char( 1 ) ) as ApiFormat,
      @EndUserText.label: 'Meaning'
      cast( 'Anthropic Messages' as abap.char( 40 ) ) as ApiFormatName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'O' as abap.char( 1 ) ) as ApiFormat,
      cast( 'OpenAI Responses' as abap.char( 40 ) ) as ApiFormatName
}
where
  Language = $session.system_language
