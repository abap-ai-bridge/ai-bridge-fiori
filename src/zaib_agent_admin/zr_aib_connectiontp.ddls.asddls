@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Connection'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_ConnectionTP
  as select from zaib_llm_conn
  association [0..1] to ZI_AIB_StatusVH as _Status on $projection.Status = _Status.Status
  association [0..1] to ZI_AIB_ApiFormatVH as _ApiFormat on $projection.ApiFormat = _ApiFormat.ApiFormat
  association [0..1] to ZI_AIB_AuthModeVH as _AuthMode on $projection.AuthMode = _AuthMode.AuthMode
{
  key conn_id               as ConnectionId,
      status                as Status,
      api_format            as ApiFormat,
      dest_name             as Destination,
      url_path              as UrlPath,
      auth_mode             as AuthMode,
      timeout_sec           as TimeoutSeconds,
      description           as Description,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      cast( local_last_changed_at as abp_locinst_lastchange_tstmpl preserving type ) as LocalLastChangedAt,
      _Status,
      _ApiFormat,
      _AuthMode
}
