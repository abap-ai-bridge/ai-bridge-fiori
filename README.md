# ABAP AI Bridge: Fiori

Maintenance apps in Fiori and the HTTP entry point for the [ABAP AI Bridge](https://github.com/abap-ai-bridge/ai-bridge). For S/4HANA from release 2023 on.

**Status:** in development, not for production. Everything here runs on ABAP Platform 2023. ABAP Cloud is checked with abaplint only, no cloud system was available. All repositories: [overview](https://github.com/abap-ai-bridge/ai-bridge#all-repositories).

| Package | Content |
| --- | --- |
| `ZAIB_BASE_ADMIN` | app for toolsets, tools, skills, access points and locks |
| `ZAIB_AGENT_ADMIN` | app for connections, models and process settings |
| `ZAIB_RAP_TOOLS` | superclass for [writing tools on RAP business objects](#writing-tools-on-rap-business-objects), and the save with their error messages |
| `ZAIB_QUERY_TOOLS` | handler `ZCL_AIB_TOOL_QUERY` for [reading tools on custom entities](docs/maintenance-app.md#create-a-tool-on-a-custom-entity) |
| `ZAIB_MCP_HTTP` | HTTP entry point `ZCL_AIB_HTTP` for AI clients |

All of them need ABAP for Cloud Development on release 2023: RAP with drafts, the transport API of SAP and the HTTP service. Older releases cannot activate them, that is why they are not in the tool base.

| Needs | For |
| --- | --- |
| [ai-bridge-base](https://github.com/abap-ai-bridge/ai-bridge-base) | everything |
| [ai-bridge-mcp](https://github.com/abap-ai-bridge/ai-bridge-mcp) | HTTP entry point |
| [ai-bridge-agent](https://github.com/abap-ai-bridge/ai-bridge-agent) | app for models. The agent calls no model before [ai-bridge-onprem](https://github.com/abap-ai-bridge/ai-bridge-onprem) is installed too |

## Installation

Start with [ai-bridge-s4-install](https://github.com/abap-ai-bridge/ai-bridge-s4-install), or with [ai-bridge-cloud-install](https://github.com/abap-ai-bridge/ai-bridge-cloud-install) if your system allows only ABAP Cloud. They describe the whole installation with the [abapgit-installation-kit](https://github.com/brandeis-consulting/abapgit-installation-kit), including everything this repository needs.

## Move from the older repositories

Until January 2027 `ZAIB_BASE_ADMIN`, `ZAIB_AGENT_ADMIN` and `ZAIB_MCP_HTTP` were part of ai-bridge-base, ai-bridge-agent and ai-bridge-mcp. Their names are unchanged, only the parent package is new. **Do this before the next pull of these repositories**, otherwise abapGit offers to delete the objects.

1. Create the package `ZAIB_FIORI` below `ZAIB` with language version *ABAP for Cloud Development*.
2. Change the parent package (superpackage) of `ZAIB_BASE_ADMIN`, `ZAIB_AGENT_ADMIN` and `ZAIB_MCP_HTTP` to `ZAIB_FIORI`. No object changes its package.
3. Connect `ZAIB_FIORI` with this repository in abapGit. Small differences in formatting, language or package attributes are fine. It must not offer to delete or create objects of these packages.
4. Pull ai-bridge-base, ai-bridge-agent and ai-bridge-mcp.

The move was done on ABAP Platform 2023 in January 2027, nothing was deleted or created anew. ADT cannot do it there: it reports success when you change the parent package or the language version of an existing package, but nothing changes. It worked with a small program that calls SAP's package interface. In SAP GUI the way should be SE21 or SE80: package properties, change mode, field *Superpackage*. That way has not been tried yet. Check the result in SE21 before you pull.

## App for tools and access points

Step-by-step guide for the people who maintain the settings: [docs/maintenance-app.md](docs/maintenance-app.md).

The app creates and changes toolsets, view tools with their fields, and access points with their toolsets or tools. It also locks and unlocks all three. The unit tests are green on ABAP Platform 2023, access points and locks were also tried there with demo data, and the user interface was checked in the browser. Not tested yet: users with restricted authorizations, and the import with abapGit into a new system. Tool descriptions per language still need a setup class or SE16.

The labels are in English and German, the language of the logon decides. For all other languages the app is in English. Messages of the checks are in English only.

1. Open the service binding `ZUI_AIB_ADMIN_O4` in ADT. After an installation with abapGit choose *Publish* first.
2. Select `Toolset`, `Tool`, `Skill`, `AccessPoint` or `ObjectLock` and choose *Preview*.
3. Create a toolset and release it.
4. Create a tool with toolset, CDS view and description, then *Add Fields of the View*. Give at least one field the role *Mandatory filter*, save and release.
   Or choose *Create from Service* in the list of tools: it creates a draft tool for each view of a service definition, see [the guide](docs/maintenance-app.md#create-tools-from-a-service-definition).
5. Create an access point. A server gets toolsets, a process gets single tools that are switched on. Save and release. The kind cannot be changed after the first save.

A new entry starts as a draft that no client sees. *Release* checks view, access control, fields and mandatory filter. A released tool is checked again with every change. *Add Fields of the View* works only in edit mode, so nobody offers new fields to the AI without having seen them. Only entries in status draft can be deleted, a toolset only without tools and access points, a tool only if no process has it.

| Who may change what | Authorization with activity 02 |
| --- | --- |
| toolsets, their tools and skills | `ZAIB_TOOL` for the toolset |
| access points, including *Offers Writing Tools* | `ZAIB_ACC` for the access point |
| add a toolset or tool to an access point, switch a tool on | `ZAIB_ACC` for the access point and `ZAIB_TOOL` for the toolset |

Locks have their own object `ZAIB_LOCK` for kind and name in upper case, so somebody can lock in an emergency without maintaining anything: activity 03 shows locks, 05 locks, 95 unlocks. *Lock* only accepts names that exist, because a lock with a typing error would do nothing. A lock works from the next call on.

The user only sees what they may maintain. Toolsets, tools and access points are customizing: the app records them in a transport request and changes nothing in a client that is closed for customizing, see [Transport requests](docs/maintenance-app.md#transport-requests). Recording has worked on ABAP Platform 2023, importing such a request into another system has not been tried yet. The behavior definitions of these three objects have `strict` instead of `strict ( 2 )`, because SAP's transport API commits while saving and `strict ( 2 )` forbids that. Locks belong to one system and work at once in every client. `ZCL_AIB_VIEW_SETUP` records nothing.

## App for connections, models and processes

Step-by-step guide for the people who maintain the settings: [docs/model-app.md](docs/model-app.md).

Publish the service binding `ZUI_AIB_AGENT_O4` in ADT and open the *Preview* of `Connection`, `Model` or `Process`. A process itself, with its instructions and tools, is an access point of kind process in the [app for tools](#app-for-tools-and-access-points). Here it only gets its model and limits.

The labels are in English and German, the language of the logon decides. For all other languages the app is in English. Messages of the checks are in English only.

| Who may change what | Authorization with activity 02 |
| --- | --- |
| connections and their models | `ZAIB_CONN` for the connection |
| model and limits of a process | `ZAIB_ACC` for the process |

- Whoever may do this decides where the data of the processes goes and what a run may cost.
- An API key only works for the destination and path for which it was entered. After a change of either, enter it again with `ZAIB_LLM_KEY_SET`. **Keys from before this version must be entered again once.**
- Model and limits of a process are customizing: the app records them in a transport request and changes nothing in a client that is closed for customizing. It works like the [app for tools](docs/maintenance-app.md#transport-requests). Recording has worked on ABAP Platform 2023, importing such a request into another system has not been tried yet. The behavior definition has `strict` instead of `strict ( 2 )`, because SAP's transport API commits while saving and `strict ( 2 )` forbids that. Connections and models belong to one system and are not recorded.

## Writing tools on RAP business objects

A tool can create, change or release something through a RAP business object. The object does what it does for every other caller: it checks the user, the values and the status. `ZCL_AIB_RAP_TOOL` is the superclass for such a tool. It works like `ZCL_AIB_TOOL`, see [A tool with its own code](https://github.com/abap-ai-bridge/ai-bridge-mcp/blob/main/docs/tool-with-own-code.md), and a release needs no more than this:

```abap
METHOD run.
  MODIFY ENTITIES OF zr_aib_demopurchordertp
    ENTITY purchaseorder EXECUTE release FROM VALUE #( ( purchaseorder = input-purchase_order ) )
    FAILED DATA(failed) REPORTED DATA(reported).
  check_response( failed = failed reported = reported ).
  output-purchase_order = input-purchase_order.
ENDMETHOD.
```

| What | How |
| --- | --- |
| Errors | `CHECK_RESPONSE` ends the tool if `FAILED` is not empty. The client gets the messages of the object, or the reason from `FAILED` if there are none |
| Unknown key | A business object must report it in `FAILED`. If it ignores unknown keys, which happens easily with actions, the tool would report a success. Test it |
| Save | Done by the call chain after `RUN`. Never use `COMMIT ENTITIES`. If a validation fails then, nothing is saved, and the client gets its messages instead of a success |
| Number assigned while saving (late numbering) | Keep `%pid` of `MAPPED` in an attribute, redefine `AFTER_SAVE` and get the number with `CONVERT KEY` |
| Authorizations | Checked by the object. Never use `IN LOCAL MODE` or `PRIVILEGED`, otherwise nobody checks them |
| Activity in `DEFINE` | `ACTIVITY_CREATE` 01, `ACTIVITY_CHANGE` 23, `ACTIVITY_EXECUTE` 16 for an action, `ACTIVITY_DELETE` 06. The user needs the same one in `ZAIB_TOOL`, besides 03 |
| Access point | needs *Offers Writing Tools* |
| Question to the person | Redefine `DESCRIBE`, for example to name supplier and amount of the order, see [Confirmation before a change](https://github.com/abap-ai-bridge/ai-bridge-base#confirmation-before-a-change) |

A complete example with reading, creating, changing and releasing purchase orders is in [ai-bridge-demo](https://github.com/abap-ai-bridge/ai-bridge-demo/blob/main/docs/purchase-orders.md). It has run on ABAP Platform 2023, through the service class and without a real HTTP call.

## HTTP entry point

The HTTP service `ZAIB_MCP` is part of the repository. Its import into a new system is not tested yet. If it is missing after the installation, create it by hand: in ADT, package `ZAIB_MCP_HTTP`, HTTP service `ZAIB_MCP` with handler class `ZCL_AIB_HTTP`. On-premise also open the service in ADT and press **Publish Locally**. The service has no node in `SICF`. If calls end with `403 Service cannot be reached`, enable it in transaction `UCON_HTTP_SERVICES`.

The address is `https://<host>:<port>/sap/bc/http/sap/zaib_mcp/<access point>`, for example `demo` for the order demo of [ai-bridge-demo](https://github.com/abap-ai-bridge/ai-bridge-demo). The demo is a separate repository.

If ADT generated its own handler class while creating the service, enter `ZCL_AIB_HTTP` instead. The generated class is empty and answers every call with an empty body.

Calls, clients and tests are described in [ai-bridge-mcp](https://github.com/abap-ai-bridge/ai-bridge-mcp).

## Development

Needs Node.js 24, no SAP system: `npm ci`, then `npm run lint`. It checks the dependencies between the packages and ABAP Cloud, GitHub Actions runs it on every push.

`test/stubs` has the signatures of SAP interfaces that abaplint does not know. They are never installed.

The tests in `ZCL_AIB_RAP_RESPONSE`, `ZCL_AIB_TOOL_QUERY`, `ZCL_AIB_ADMIN_TEST`, `ZCL_AIB_TOOL_VIEW_TEST` and `ZCL_AIB_AGENT_ADMIN_TEST` need the system because of RAP and CDS.

## License

Apache License 2.0
