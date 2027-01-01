# Maintenance app: connections, models and processes

This guide is for everybody who decides which language model the ABAP system calls and what a run may cost. Tools, access points and locks have their own app, see [its guide](maintenance-app.md).

**Not for production yet.** Recording of process settings in transport requests is new. It has worked in one system, importing such a request into another system has not been tried. Behavior for users with restricted authorizations has not been tested.

The examples show the processes of [ai-bridge-demo](https://github.com/abap-ai-bridge/ai-bridge-demo), which you install separately. This guide uses the English labels. With a German logon the labels are in German, messages stay in English.

**Data leaves the system.** Questions and tool results go to the model provider. Whoever maintains connections and models decides where they go.

## The three areas

| Area | What you decide there | Example |
| --- | --- | --- |
| Connection | provider, SM59 destination and sign-in | `ANTHROPIC` |
| Model | an alias for a model of the provider, so that processes do not know its exact ID | `STANDARD` |
| Process | model and limits of a process | `DEMO_AGENT` |

They build on each other: a process uses a model, a model uses a connection. The process itself, with its instructions and tools, is an access point of kind *process* in the [app for tools](maintenance-app.md).

## Open the app

1. In ADT open the service binding `ZUI_AIB_AGENT_O4`. After a new installation choose *Publish* first.
2. Select the entity `Connection`, `Model` or `Process` and choose *Preview*. Each entity opens in its own browser page.
3. Sign in and choose *Go* to load the list.

To change an entry, open it with a click on its row and choose *Edit*.

If the list stays empty, you probably lack the [authorization](#authorizations): the app only shows what you may maintain.

## Create a connection

The SM59 destination must exist, see [Setup](https://github.com/abap-ai-bridge/ai-bridge-onprem#setup).

1. Open `Connection` and choose *Create*.
2. Fill in the fields:

   | Field | Meaning |
   | --- | --- |
   | Connection | name with A to Z, 0 to 9 and `_`, cannot be changed later |
   | Format | *Anthropic Messages* or *OpenAI Responses* |
   | Destination (SM59) | HTTP destination of type G |
   | Path | empty means the standard path of the format, otherwise it starts with `/` |
   | Sign-In | *API key of this connection* or *The destination signs in* |
   | Timeout in Seconds | 0 means 300 |

3. Save and choose *Release*. Only a released connection is used.
4. For *API key of this connection*, start report `ZAIB_LLM_KEY_SET` in SA38 and enter the key there. The app never shows or accepts a key.

![Connection ANTHROPIC with destination and sign-in](images/connection-detail.png)

**After a change of destination or path, enter the API key again.** A key only works for the destination and path for which it was entered. Until then no process can use a connection with its own API key.

*Withdraw* stops a connection for all its models at once. *Back to Draft* does the same and allows you to delete it, if it has no models.

## Create a model

1. Open `Model` and choose *Create*.
2. Fill in the fields:

   | Field | Meaning |
   | --- | --- |
   | Model | alias with A to Z, 0 to 9 and `_`, cannot be changed later |
   | Connection | connection to the provider |
   | Model ID of the Provider | exact ID from the documentation of the provider |
   | Maximum Output Tokens | per answer, 0 means 16,000 |
   | Effort | passed on to the provider, for example `low`, `medium` or `high`. Set it for every reasoning model of OpenAI |

3. Save. A model has no status, it works at once if its connection is released.

![Model STANDARD with connection and model ID](images/model-detail.png)

To move all processes to a newer model, change the model ID of the alias. The processes stay as they are.

## Set model and limits of a process

1. Create the access point of kind *process* first, in the [app for tools](maintenance-app.md).
2. Open `Process` and choose *Create*.
3. Fill in the fields:

   | Field | Meaning |
   | --- | --- |
   | Process | access point of kind *process*, cannot be changed later |
   | Model Alias | alias from `Model` |
   | Maximum Model Calls | per run, 0 means 10 |
   | Maximum Tokens | per run, input and output together, 0 means 200,000 |

4. Save. The new values are used from the next run on.

![Process DEMO_AGENT with model alias and limits](images/process-detail.png)

The token limit is checked after each model call, so one call can exceed it. Also set a spending limit at the provider.

## Transport requests

Model and limits of a process are customizing. Change them in the development system and transport them, see [Transport requests](maintenance-app.md#transport-requests) in the guide of that app. You need an open customizing request before you save, the guide says how to get one. The model alias must exist in the target system.

Connections, models and API keys are not recorded. Maintain them in every system, also in production.

## Authorizations

| Task | Authorization object | Activity | Checked for |
| --- | --- | --- | --- |
| show and maintain connections and their models | `ZAIB_CONN` | 02 | connection |
| enter an API key | `ZAIB_CONN` | 02 | connection |
| show and maintain model and limits of a process | `ZAIB_ACC` | 02 | process |

There is no right to only display: only users who may change an entry can see it.

These authorizations are for maintenance only. To *run* a process, a user needs `ZAIB_PROC` with activity 16 for the process and `ZAIB_TOOL` with activity 03 for its tools.

## Problems

| What you see | Reason and solution |
| --- | --- |
| The list is empty | Choose *Go*. If it stays empty, you may not maintain any entry, see [Authorizations](#authorizations) |
| *Delete* is not available | A connection must be in status Draft and have no models. A model must not be used by a process |
| `... is not an access point of kind process.` | Create it in the [app for tools](maintenance-app.md) first. The kind of an existing access point cannot be changed |
| `The path must start with /.` | Correct the path, or leave it empty |
| A process stops after a change of the connection | Enter the API key again with `ZAIB_LLM_KEY_SET` |
| Something else goes wrong in a run | See the status in [What a run does](https://github.com/abap-ai-bridge/ai-bridge-agent#what-a-run-does) and table `ZAIB_LLM_RUN` |
