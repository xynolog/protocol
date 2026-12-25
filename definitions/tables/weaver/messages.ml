open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Weaver_messages

(* The row of a divergence reconcile gives [reason] for: the resource is one
   of the catalog [that]. *)
let divergent reason ~that =
  {
    name = "divergent-" ^ reason;
    level = Warn;
    situation =
      "A resource of the catalog " ^ that
      ^ " (WEAVER.md § Reconcile), before it is healed: `{resourceId}` is the \
         resource.";
    message = "Reconcile divergence: healing from the record";
    fields = [ ("resourceId", "{resourceId}"); ("reason", reason) ];
    carries = [];
  }

(* The row of a divergence of a conversation: one the knowledge base lists
   [that]. *)
let conversation_divergent reason ~that =
  {
    name = "divergent-" ^ reason;
    level = Warn;
    situation =
      "A conversation of the knowledge base " ^ that
      ^ " (WEAVER.md § Reconcile), before it is healed: `{conversationId}` is \
         the conversation.";
    message = "Reconcile divergence: healing from the record";
    fields = [ ("conversationId", "{conversationId}"); ("reason", reason) ];
    carries = [];
  }

let v =
  Author.table "weaver" "messages" ~stamp
    {
      comment =
        "The words of the Weaver's refusals to start and of the messages it \
         logs that a reader of its output relies on (WEAVER.md), word for \
         word. `boot` is each refusal to start whose words are stated, written \
         in definitions/tables/service_environment/boot_refusals.ml's `line`, \
         once, to stderr, before the service exits with that table's \
         `exitCode`: a row that names `bootRefusal` is that table's refusal of \
         that name, its `{service}` `weaver` and its `{schema}` \
         `WeaverConfig`. A refusal to start with no row here is the \
         implementation's to word. `logged` is each message of its own it \
         logs, at its `level`, with the facts named in `fields`, each of the \
         form given, and the facts named in `carries` beside them. A field's \
         `{name}` is filled as the row's `situation` says, and nothing else in \
         it varies. A message other services log too, such as `confirmed`, is \
         definitions/tables/service_telemetry/messages.ml's. Reconcile's \
         divergence has a row for each `reason` it gives, and a resource or a \
         conversation that differs in several ways is logged once, with one of \
         them.";
      boot =
        [
          Shared_boot_refusal
            {
              name = "unnamed";
              situation =
                "Started without `--config <path>` or `--config=<path>` naming \
                 a path.";
              boot_refusal = "unnamed";
            };
          Shared_boot_refusal
            {
              name = "unreadable";
              situation = "The path names no file the service can read.";
              boot_refusal = "unreadable";
            };
          Shared_boot_refusal
            {
              name = "not-json";
              situation = "The file is not JSON.";
              boot_refusal = "not-json";
            };
          Shared_boot_refusal
            {
              name = "invalid";
              situation = "The document is not a WeaverConfig.";
              boot_refusal = "invalid";
            };
          Shared_boot_refusal
            {
              name = "no-service-account";
              situation =
                "`XYNOLOG_OIDC_CLIENT_ID` or `XYNOLOG_OIDC_CLIENT_SECRET` is \
                 unset or empty.";
              boot_refusal = "no-service-account";
            };
          Shared_boot_refusal
            {
              name = "unset";
              situation =
                "The variable `graph.passwordEnv` names is unset or empty.";
              boot_refusal = "unset";
            };
        ];
      logged =
        [
          {
            name = "frame-unrecorded";
            level = Error;
            situation =
              "A frame on a channel of the record that carries no recorded \
               event (WEAVER.md § What it follows): `{channel}` is the \
               channel. `error` says why it carries none.";
            message =
              "A frame on a channel of the record is not a recorded event";
            fields = [ ("channel", "{channel}") ];
            carries = [ "error" ];
          };
          divergent "missing-node" ~that:"that the graph does not have";
          divergent "archived-mismatch"
            ~that:"whose archived flag in the graph is not the record's";
          divergent "entity-types-mismatch"
            ~that:"whose entity types in the graph are not the record's";
          divergent "annotation-set-mismatch"
            ~that:
              "of which the graph and the record do not hold the same \
               annotations";
          divergent "annotation-creator-unrecorded"
            ~that:
              "with an annotation in the graph whose creator the record does \
               not state";
          divergent "annotation-content-mismatch"
            ~that:
              "with an annotation in the graph that is not what the graph is \
               to hold of the record's";
          conversation_divergent "missing-conversation"
            ~that:"that the graph does not have";
          conversation_divergent "conversation-turns-mismatch"
            ~that:
              "of which the graph and the record do not hold the same turns, \
               each after the same one and with the same message";
          conversation_divergent "conversation-given-mismatch"
            ~that:
              "in which the graph and the record do not say a model was given \
               the same texts";
          {
            name = "rebuild-malformed";
            level = Error;
            situation =
              "A `weave:rebuild` whose payload is not its channel's (WEAVER.md \
               § Rebuild): `{fault}` is the payload's first fault, in the \
               words TRANSPORT-CONTRACT.md § Identity says a fault in.";
            message = "A weave:rebuild that is no rebuild command was passed by";
            fields = [ ("error", "{fault}") ];
            carries = [];
          };
        ];
    }
