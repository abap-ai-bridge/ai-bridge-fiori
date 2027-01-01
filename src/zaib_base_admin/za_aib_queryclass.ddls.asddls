@EndUserText.label: 'AI Bridge: Confirmation of a Query Class'
define root abstract entity ZA_AIB_QueryClass
{
  // Typed in, so that nobody confirms a class without knowing its name
  @EndUserText.label: 'Query Class'
  @EndUserText.quickInfo: 'Class behind the custom entity, annotation ObjectModel.query.implementedBy'
  QueryClass           : abap.char( 30 );
  @EndUserText.label: 'It Checks Authorizations'
  @EndUserText.quickInfo: 'The user only gets data that they may see'
  ChecksAuthorizations : abap_boolean;
  @EndUserText.label: 'It Only Reads'
  @EndUserText.quickInfo: 'It changes no data and commits nothing'
  OnlyReads            : abap_boolean;
}
