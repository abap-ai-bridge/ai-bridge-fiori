@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Models'
define view entity ZI_AIB_ModelVH
  as select from zaib_llm_model
{
      @EndUserText.label: 'Model Alias'
      @ObjectModel.text.element: ['Description']
  key model_alias as ModelAlias,
      @EndUserText.label: 'Description'
      description as Description
}
