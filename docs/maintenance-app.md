# Maintenance app: toolsets, tools, skills, access points and locks

This guide is for everybody who decides which data of the ABAP system an AI may use. Model connections and limits of processes have their own app, see [its guide](model-app.md).

**Not for production yet.** Recording in transport requests is new. It has worked in one system, importing such a request into another system has not been tried. Behavior for users with restricted authorizations has not been tested.

This guide uses the English labels. With a German logon the labels are in German, messages stay in English.

The examples and screenshots show the order demo of [ai-bridge-demo](https://github.com/abap-ai-bridge/ai-bridge-demo), which is not part of the product.

## The five areas

| Area | What you decide there | Example |
| --- | --- | --- |
| Toolset | a group of tools that belong together, also the unit for authorizations | `DEMO` |
| Tool | one function for the AI, usually a search on a CDS view | `demo_order_search` |
| Skill | an instruction for the AI on how to do one kind of work with the tools of a toolset | `check-late-orders` |
| Access Point | who gets which tools: a *server* for AI clients that call in, or a *process* in which ABAP calls a model | `DEMO`, `DEMO_AGENT` |
| Object Lock | emergency stop for an access point, a toolset or a tool | |

An AI client can use a tool only if tool, toolset and access point are all released, none of them is locked, and the user is authorized for the tool. A process skips the toolset assignment: it gets single tools.

## Open the app

1. In ADT open the service binding `ZUI_AIB_ADMIN_O4`. After a new installation choose *Publish* first.
2. Select the entity `Toolset`, `Tool`, `Skill`, `AccessPoint` or `ObjectLock` and choose *Preview*. Each entity opens in its own browser page.
3. Sign in and choose *Go* to load the list.

![List of toolsets with the buttons for status, Create and Delete](images/toolset-list.png)

To change an entry, open it with a click on its row and choose *Edit*. The buttons for the status are on the page of the entry. In the list they are active once you select a row.

If the list stays empty, you probably lack the [authorization](#authorizations): the app only shows what you may maintain.

## Status

Every toolset, tool, skill and access point has a status. It only changes through the buttons, never by editing a field.

| Status | Works for callers | Button that leads there |
| --- | --- | --- |
| Draft | no | *Back to Draft*, also the status of every new entry |
| Released | yes | *Release* |
| Deprecated | yes | *Deprecate*, only from Released |
| Removed | no | *Withdraw*, only from Released or Deprecated |

- **Draft has two meanings.** The status *Draft* means "not visible for callers yet". Independent of that, SAP Fiori keeps your unsaved changes as a draft version until you choose *Create* or *Save*.
- A change of a released entry works as soon as you save it.
- Only entries in status Draft can be deleted. If *Delete* is not available, see [Problems](#problems).

## Create a toolset

1. Open `Toolset` and choose *Create*.
2. Enter a name with A to Z, 0 to 9 and `_`, and a description. The name cannot be changed later.
3. Save and choose *Release*.

## Create a tool on a CDS view

The view needs an access control (DCL) and `@AccessControl.authorizationCheck: #MANDATORY`. Without both the tool cannot be released, because a view without access control shows all rows to everybody.

1. Open `Tool` and choose *Create*.
2. Fill in the header:

   | Field | Meaning |
   | --- | --- |
   | Tool | name for the AI, only a to z, 0 to 9 and `_`, cannot be changed later |
   | Toolset | decides who may maintain the tool, and which servers offer it |
   | Description for the AI | the AI chooses the tool by this text, so say what it finds and what it returns |
   | Kind | keep *CDS View* for a CDS view |
   | Source | name of the CDS view. The value help lists the views, you can also type a name |
   | Maximum Rows | limit for one call, 50 is the default |

3. Choose *Add Fields of the View*. The app adds all fields that are not in the list yet.

   The button only works in edit mode: for an existing tool choose *Edit* first, a new tool is already in edit mode. The AI gets the new fields after you save.
4. Delete the fields that the AI must not see, and maintain the others:

   | Column | Meaning |
   | --- | --- |
   | Name for the AI | unique, letters, digits and `_` |
   | Role | *Output only*, *Optional filter* or *Mandatory filter* |
   | Filter | *One value*, *Range (From and To)* or *List of values* |
   | Leading Zeros | adds and removes leading zeros, for example of customer numbers |
   | Description for the AI | meaning of the field |
   | Data Protection, Placeholder Type | only matter if the toolset has [data protection](#data-protection) |

5. Give at least one field the role *Mandatory filter*. Without one the tool cannot be released, so that nobody can read the whole view.
6. Save and choose *Release*. The app now checks view, access control and fields. Every later change of a released tool is checked again.

The finished demo tool looks like this:

![Tool demo_order_search with its header and seven fields](images/tool-detail.png)

*Kind* decides what *Source* means and what its value help lists. So choose the kind first:

| Kind | Handler class behind it | Source |
| --- | --- | --- |
| CDS View | `ZCL_AIB_TOOL_VIEW` | name of the CDS view |
| Custom Entity | `ZCL_AIB_TOOL_QUERY` | name of the [custom entity](#create-a-tool-on-a-custom-entity) |
| Own Code | your own class. If it has no tool yet, type its name into *Kind* | key of the tool: `INVOICE_CHECK` stands for the local class `lcl_invoice_check` in your class |

Without a search term the value help of *Source* lists your own objects, whose names start with Z or Y. Search for a part of the name to find all others too: views of SAP, and own objects in a namespace such as `/FIRMA/`. The list ends after 1000 entries, also for own objects, and the search finds the rest.

![Value help of Source with the search term aib_demo and nine CDS views](images/tool-source-help.png)

Without [ai-bridge-fiori-onprem](https://github.com/abap-ai-bridge/ai-bridge-fiori-onprem) it only finds objects in software components for ABAP Cloud, and for own code only keys that a tool uses already. You can always type a name.

A tool with its own code has no fields. See [Tools with their own code](https://github.com/abap-ai-bridge/ai-bridge-base#tools-with-their-own-code).

### Ask before a change

*Ask Before a Change* matters for tools that change data. The person in front of the AI client is asked before the tool runs:

| Value | Meaning |
| --- | --- |
| If the client can ask | otherwise the tool runs without a question |
| Always, otherwise do not run | recommended for deleting and for releases. Clients that cannot ask cannot use the tool |
| Always, approval on a page in SAP | the person gets a link and agrees in SAP. Works with every client, but the person must be able to open the SAP system in the browser |
| Never | nobody is asked |

See [Confirmation before a change](https://github.com/abap-ai-bridge/ai-bridge-base#confirmation-before-a-change).

### Show the result

*Show the Result* decides what the person in front of the AI client sees of the result:

| Value | Meaning |
| --- | --- |
| Only in the answer of the AI | the AI reads the result and writes about it |
| Also as a table in the chat | AI clients that can show pages, such as Claude Desktop, show the result as a table to sort and search. Others ignore the setting |

A table appears for every call. Choose it for tools whose result the person wants to see, not for tools that the AI only needs in between. See [Results as a table in the chat](https://github.com/abap-ai-bridge/ai-bridge-base#results-as-a-table-in-the-chat).

### How the call runs

*How the Call Runs* helps with tools that take long:

| Value | Meaning |
| --- | --- |
| Directly, the client waits | the normal case |
| In the background if the client can | the AI client gets a number at once and fetches the result later. Clients that cannot do that wait as before |

See [Long calls in the background](https://github.com/abap-ai-bridge/ai-bridge-base#long-calls-in-the-background).

## Create a skill

A skill tells the AI how to do one kind of work with the tools of a toolset: which tools it uses in which order, and what it must watch out for.

1. Open `Skill` and choose *Create*.
2. Fill in the fields:

   | Field | Meaning |
   | --- | --- |
   | Skill | name with a to z, 0 to 9 and single hyphens, for example `check-late-orders`. Cannot be changed later |
   | Toolset | only users who can use at least one of its tools get the skill |
   | Description for the AI | the AI chooses the skill by this text, so say when to use it |
   | Text of the Skill | the instruction in Markdown. Without a header of its own, it is made from name and description |

3. Save and choose *Release*.

Everybody who may use the toolset can read the text. A skill gives no rights: every call it leads to is checked like any other. See [Skills](https://github.com/abap-ai-bridge/ai-bridge-base#skills).

## Create a tool on a custom entity

A custom entity has no data of its own: an ABAP class, the query class, delivers the rows. An access control (DCL) is not possible. So nobody but the class can check what a user may see, and the app cannot find out whether it does. **A person has to look at the class and confirm it**, otherwise the tool can neither be released nor called.

The fastest way is [Create from Service](#create-tools-from-a-service-definition). By hand it works like a tool on a view, with these differences:

1. Choose the kind *Custom Entity*, enter the custom entity in *Source* and save once.
2. Look at the query class in ADT, its name is in the annotation `@ObjectModel.query.implementedBy` of the entity. Check both:
   - It checks the authorizations of the user, with `AUTHORITY-CHECK` or by reading views with an access control.
   - It only reads: no `INSERT`, `UPDATE`, `MODIFY`, `DELETE`, no `COMMIT`, no call that changes something.
3. Choose *Confirm Query Class*, enter the name of the class and set both answers to *Yes*.

   ![Dialog Confirm Query Class with the class and the two answers](images/tool-query-dialog.png)

   The tool then shows the class, your name and the time. The name is left out in this picture:

   ![Released tool shop_customer_total with confirmed query class and time](images/tool-query-confirmed.png)

4. Choose *Release*.

The confirmation is valid for this class and this entity, and it goes into the transport request with the tool. After a change of the entity in the tool, or if the entity gets another query class, confirm again. **The app does not notice a change inside the class.** Whoever changes the class has to keep the two promises.

What the tool does with the class:

| Topic | Behavior |
| --- | --- |
| Filters | the class gets them as ranges and as SQL condition. It cannot read them as a tree |
| Wrong rows | if a row does not match the filter, the whole answer is refused. So a class that ignores a filter shows nothing by mistake |
| Too many rows | the tool cuts after *Maximum Rows*, also if the class ignores the paging |
| Fields | only the fields of the tool reach the AI, whatever the class returns |
| Sorting, search, totals, aggregation | not requested |
| Entities with parameters | not supported |
| Errors | the text of an exception of the class goes to the AI, except with [data protection](#data-protection) |

An example is in [ai-bridge-demo](https://github.com/abap-ai-bridge/ai-bridge-demo/blob/main/docs/custom-entity.md).

## Create tools from a service definition

**On premise you also need [ai-bridge-fiori-onprem](https://github.com/abap-ai-bridge/ai-bridge-fiori-onprem)**. Without it the app only finds service definitions in software components for ABAP Cloud, such as `ZLOCAL`. Services in normal customer packages (software component `HOME`) and services of SAP are then `not found`.

If there is a service definition for your data already, for example of a Fiori app, the app can create a tool for each of its views and custom entities. Nothing is generated: you get the same tools as above, with the fields filled in.

1. Open `Tool` and choose *Create from Service* above the list.
2. Fill in the dialog:

   | Field | Meaning |
   | --- | --- |
   | Toolset | must exist, all new tools belong to it |
   | Service Definition | for example `ZUI_MY_ORDERS`, not the service binding |
   | Only This Entity | name in the service or name of the view. Empty: all entities |
   | Start of the Tool Names | empty: name of the toolset. `shop` and the entity `SalesOrder` become `shop_sales_order` |

   ![Dialog Create from Service with toolset, service definition, entity and start of the tool names](images/tool-from-service-dialog.png)

3. Confirm. If the app has a warning, it shows it and asks once more, nothing is saved until you agree. Then it shows the transport request.

   ![Warning that a tool cannot be released without an access control with #MANDATORY](images/tool-from-service-warning.png)

4. Choose *Go* to see the new tools. The list does not refresh itself. They have the status *Draft*, so no AI can call them yet.
5. Open each tool, choose *Edit* and go through it as in [Create a tool on a CDS view](#create-a-tool-on-a-cds-view): improve the description, delete fields that the AI must not see, set the filters. Then release it. Delete the tools that you do not need.

The new tool for the bookings of SAP's flight service:

![Draft shop_booking with 13 fields, travelID is the mandatory filter and bookingID an optional one](images/tool-from-service-draft.png)

What the app fills in:

| Value | Comes from |
| --- | --- |
| Name for the AI | name of the field in the view |
| Description for the AI, tool | name of the entity and the mandatory filter, in English. Replace it by a better text |
| Description for the AI, field | label of the field in the language of your logon. Without a label in this language: the words of the field name |
| Mandatory filter | first key field |
| Optional filter | the other key fields |
| Leading Zeros | data type of the field |

So an order tool finds one order, and an item tool finds all items of an order. For a search by other fields, change the roles. Numbers and UUIDs cannot be filters: a tool without another key field gets no mandatory filter, and you choose one before the release.

**Cannot be released, no access control with #MANDATORY:** many views for apps have `#CHECK` or `#NOT_REQUIRED`. The app creates the draft anyway and says so in this dialog, later the draft itself does not show it. *Release* refuses it, because such a view may show all rows to everybody. Create your own view on top of it with the same field names, an access control and `#MANDATORY`, and enter it in the tool as *Source*. Then release the tool. This also affects the value helps of a service: delete these drafts, or create the tools one by one with *Only This Entity*.

**Cannot be released, confirm the query class ... first:** the entity is a custom entity. See [Create a tool on a custom entity](#create-a-tool-on-a-custom-entity), from step 2 on.

The app skips an entity and tells you why:

| Reason | What you can do |
| --- | --- |
| `View ... is not released for ABAP Cloud.` | SAP view without release. A tool cannot read it, even if it has an access control. Create your own view on top of a released SAP view, with an access control and `#MANDATORY` |
| `a tool of this name exists already` | nothing is overwritten. Use another start for the names if you want a second tool |
| `tool name longer than 40 characters` | use a shorter start for the names |
| `view with parameters`, `custom entity with parameters`, `custom entity without a query class`, `not a view` | no tool is possible at the moment |

The tool reads the view and not the OData service. Logic of the service is missing: fields that are calculated by a class (virtual elements) are left out, and filters that the service adds do not apply. Later changes of the service definition do not change the tools. To get tools for new entities, run it again.

## Create an access point

![List with two servers and one process](images/access-point-list.png)

1. Open `AccessPoint` and choose *Create*.
2. Choose the kind. **It cannot be changed after the first save.**

   | Kind | Use it when | Gets |
   | --- | --- | --- |
   | Server for AI clients | a client such as Claude Code calls in through [ai-bridge-mcp](https://github.com/abap-ai-bridge/ai-bridge-mcp) | toolsets |
   | Process that calls a model | an ABAP program asks a model through [ai-bridge-agent](https://github.com/abap-ai-bridge/ai-bridge-agent) | single tools |

3. Fill in the other fields:

   | Field | Meaning |
   | --- | --- |
   | Access Point | name with A to Z, 0 to 9 and `_`. For a server it is the last part of the address, so it cannot be changed later |
   | Offers Writing Tools | only for servers. Without it, tools that change data are hidden. Callers still need their own authorization for each writing tool |
   | Calls per Minute | limit per user, 0 means 30 |
   | Log in SAP, Log at the Edge | see [How much is logged](#how-much-is-logged) |
   | Language of the Texts | the AI gets the tool descriptions in this language |
   | Instructions for the AI | text about all tools of this access point, for example what the AI has to ask for first |

4. Add the tools:
   - **Server:** add toolsets under *Toolsets (Server)*. All released tools of these toolsets are offered.
   - **Process:** add tools under *Tools (Process)* and set *Switched On*. *Mandatory* means that the process does not start if the user may not use this tool.
5. Save and choose *Release*.

A server with one toolset:

![Access point DEMO of kind server with toolset DEMO](images/access-point-server.png)

A process with one mandatory tool:

![Access point DEMO_AGENT of kind process with tool demo_order_search](images/access-point-process.png)

A process also needs a model and limits. Maintain them in the [app for models](model-app.md).

## How much is logged

Toolsets and access points have the field *Log in SAP*:

| Value | What is logged |
| --- | --- |
| Full, with arguments | every call with its arguments |
| Short, without arguments | every call, but not what was asked for |
| None, only errors and writing | only refused, failed and writing calls, without arguments |
| Not set | at an access point: the toolset decides. At a toolset: full |

The access point wins over its toolsets. A change works from the next call on. Details are in [ai-bridge-base](https://github.com/abap-ai-bridge/ai-bridge-base#how-much-is-logged).

*Log at the Edge* has the same values. It is meant for the [edge](https://github.com/abap-ai-bridge/ai-bridge-edge), an MCP server in front of SAP with its own log. *Not set* at both means there: the setting of the edge counts. A change reaches the edge after five minutes at the latest. Without an edge the field has no effect.

## Data protection

A toolset can hide real values from the AI. It is off by default, and nothing changes as long as it is off. It has been tested on ABAP Platform 2023, but not with a real model yet.

With *Data Protection* at the toolset the AI gets placeholders such as `CUSTOMER_K7M2QX` and works with them. The person gets the answer with the real values. You decide for each field of a tool what the AI sees, in the column *Data Protection*:

| Value | The AI sees | Use it for |
| --- | --- | --- |
| Real value | everything | status, currency, material group |
| Placeholder | a placeholder. Enter a *Placeholder Type* in capital letters, for example `CUSTOMER` | customer number |
| Name, only for the person | nothing. The person sees the name next to the number. Enter the same *Placeholder Type* as at the number | customer name |
| Roughly | year and month, the first two characters, or a number rounded down to its first two digits and at least to tens: 128500 becomes 120000, 99.50 becomes 90, and everything below 10 becomes 0 | date, amount, postal code |
| Hidden | nothing | phone number |
| Not decided | the tool is not offered | |

Do it in this order:

1. Maintain *Data Protection* for the fields of all released tools of the toolset.
2. Open the toolset, switch *Data Protection* on and save. If something is missing, the app names the tool and the field and saves nothing.

- **AI clients that call in do not see the tools of such a toolset any more.** So far only [ai-bridge-agent](https://github.com/abap-ai-bridge/ai-bridge-agent#placeholders-instead-of-real-data) works with placeholders. Create a toolset of its own if clients still need the tools.
- Tools with their own code and writing tools are only possible if their class supports it, see [ai-bridge-base](https://github.com/abap-ai-bridge/ai-bridge-base#data-protection).
- Use the same placeholder type for the same thing in all tools.
- Filters on fields that are hidden, rough or a name disappear, and so do ranges on placeholders.

## Transport requests

Toolsets, skills, tools with their fields, and access points with their assignments are customizing. Change and release them in the development system and transport them. What happens when you save depends on the client setting in transaction SCC4:

| Changes in the client | What the app does |
| --- | --- |
| automatic recording | records the entry in your open customizing request for the AI Bridge and shows its number. If you have none, it saves nothing and says so |
| without automatic recording | also needs an open request to save, because the app cannot tell this setting from automatic recording. SAP's interface then records nothing and does not say so, so transport the entry by hand |
| no transports allowed | saves and tells you that nothing was recorded |
| no changes allowed | shows everything, *Create*, *Edit*, *Delete* and the status buttons are not available |

- An entry is always recorded completely: a tool with all its fields, an access point with all its toolsets and tools. A deleted entry is recorded too and disappears in the target system.
- **Only requests whose description starts with `AI Bridge` are used**, so nothing lands in a request for something else. If you have several, the newest one counts.
- **Create the request before you save:** run the class `ZCL_AIB_NEW_REQUEST` in ADT with F9. It shows the request that the app will use and creates one if you have none. Your draft is kept until then.
- The app only uses requests with the attribute `SAP_CUS_TRANSPORT_CATEGORY`. Requests from this class have it, requests from SE10 may not.
- If recording fails, nothing is saved. If saving fails for another reason, the entry may already be in the request. That does no harm.
- Transport the CDS view and its access control first. Until they are there, the tool answers with an error.
- Locks are not recorded. They belong to one system and also work in a production client.

## Lock something in an emergency

A lock works from the next call on, for all users. It needs no change of the locked entry, and the status stays as it is.

1. Open `ObjectLock` and choose *Lock*.
2. Choose the kind (access point, toolset or tool) and the name, and enter a reason.
3. Confirm. The list shows who locked what, when and why.

![Dialog Lock with kind, name and reason](images/lock-dialog.png)

To unlock, select the row and choose *Unlock*.

Lock the smallest thing that solves the problem. Locking a toolset stops its tools at every access point, locking an access point stops all its tools.

## Authorizations

| Task | Authorization object | Activity | Checked for |
| --- | --- | --- | --- |
| show and maintain toolsets, tools and skills | `ZAIB_TOOL` | 02 | toolset |
| show and maintain access points | `ZAIB_ACC` | 02 | access point |
| add a toolset or tool to an access point, switch a tool on | `ZAIB_ACC` and `ZAIB_TOOL` | 02 | access point, and toolset |
| show locks | `ZAIB_LOCK` | 03 | kind and name |
| lock | `ZAIB_LOCK` | 05 | kind and name |
| unlock | `ZAIB_LOCK` | 95 | kind and name |

- There is no right to only display. Except for locks, only users who may change an entry can see it.
- In `ZAIB_LOCK` the kind is `A` access point, `S` toolset or `T` tool. Enter names in upper case, also those of tools.
- Whoever locks also needs activity 03, otherwise they do not see the lock afterwards.
- These authorizations are for maintenance only. To *use* a tool, a user needs `ZAIB_TOOL` with activity 03 for toolset and tool.

## Problems

| What you see | Reason and solution |
| --- | --- |
| *Create* and *Edit* are missing | You may not maintain the entry, or the client is closed for customizing, see [Transport requests](#transport-requests) |
| `Not saved: you have no open customizing request "AI Bridge..." ...` | Run `ZCL_AIB_NEW_REQUEST` with F9 in ADT, then save again |
| `... was not recorded: ...` | The transport system refused the entry, the text says why. Nothing was saved |
| The list is empty | Choose *Go*. If it stays empty, you may not maintain any entry, see [Authorizations](#authorizations) |
| Buttons without a text, or old labels, after an update of the app | The browser still has the old description of the app in its cache. Clear the cache or open the app in a private window |
| The list of locks still asks you to set filters after *Go* | There are no locks that you may see |
| Saving fails after you deleted a field of a tool | The app still has the old version of the tool. Choose *Refresh* in the message and save again, the deletion is kept |
| *Delete* is not available | The status is not Draft. Or a toolset still has tools or skills or is assigned to an access point, or a tool is assigned to a process |
| `No mandatory filter configured.` | Give at least one field the role *Mandatory filter* |
| `... needs an access control and authorizationCheck #MANDATORY.` | Change the CDS view, then release the tool again |
| `Data protection is not possible yet, tool ...` | The text names tool and field. Maintain the field or set the tool back to Draft, see [Data protection](#data-protection) |
| `Confirm the query class of ... first.` | The tool reads a custom entity, see [Create a tool on a custom entity](#create-a-tool-on-a-custom-entity). Appears again if the entity got another class |
| `No query class found for ...` | It is no custom entity, or the app does not see it: for objects outside of ABAP Cloud you need [ai-bridge-fiori-onprem](https://github.com/abap-ai-bridge/ai-bridge-fiori-onprem) |
| *Confirm Query Class* is not available | the kind is not *Custom Entity*, or it is not saved yet |
| `A server gets its tools through toolsets, not one by one.` | Delete the rows under *Tools (Process)* |
| `A process gets single tools, not toolsets.` | Delete the rows under *Toolsets (Server)* |
| `You may not maintain toolset ...` | You need `ZAIB_TOOL` with activity 02 for this toolset, also to assign it |
| `... does not exist, nothing was locked.` | The name is wrong. Choose it from the value help |
| A released tool does not appear in the AI client | Check the status of toolset and access point, the locks, and the authorization of the user. `REASON` in table `ZAIB_AUDIT` tells why a call was rejected, see [What a call goes through](https://github.com/abap-ai-bridge/ai-bridge-base#what-a-call-goes-through) |
