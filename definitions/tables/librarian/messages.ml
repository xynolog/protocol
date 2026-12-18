open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_messages

let v =
  Author.table "librarian" "messages" ~stamp
    {
      comment =
        "The words of a Librarian's refusals to start on its document or its \
         environment (LIBRARIAN.md § Settings), word for word. A text's \
         `{name}` is filled as the row's `situation` says, and nothing else in \
         it varies. `boot` is each such refusal, written in \
         definitions/tables/service_environment/boot_refusals.ml's `line`, \
         once, to stderr, before the service exits with that table's \
         `exitCode`: a row that names `bootRefusal` is that table's refusal of \
         that name, its `{service}` `librarian` and its `{schema}` \
         `LibrarianConfig`; any other row is the Librarian's own. A refusal \
         names the member of the document that is refused, and never a \
         variable the document names: a secret written where its variable's \
         name belongs is a value found in the document.";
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
          Own_boot_refusal
            {
              name = "invalid";
              situation =
                "The document is not a LibrarianConfig: `{path}` is the path \
                 as it was given, and `{reasons}` one line of \
                 definitions/tables/worker/messages.ml's `reasons`, for the \
                 first way it is not.";
              refusal =
                "{path} is not a librarian configuration document \
                 (LibrarianConfig):\n\
                 {reasons}";
            };
          Own_boot_refusal
            {
              name = "graph-in-memory";
              situation = "A graph whose `type` is `memory`.";
              refusal =
                "graph.type is memory: a graph held in the librarian's own \
                 memory is not the graph the Weaver writes";
            };
          Own_boot_refusal
            {
              name = "vectors-in-memory";
              situation = "A vector index whose `type` is `memory`.";
              refusal =
                "vectors.type is memory: an index held in the librarian's own \
                 memory is not the index the Smelter writes";
            };
          Own_boot_refusal
            {
              name = "settle-too-long";
              situation =
                "A `gather.settleTimeoutMs` that, with the milliseconds a \
                 gather can wait for the graph (LIBRARIAN.md § The knowledge \
                 graph), is not less than `heldJobStallMs` of \
                 definitions/tables/client/timing.ml: `{heldJobStallMs}` is \
                 that, `{graphWaitMs}` the wait for the graph, and `{bound}` \
                 the first less the second, each in decimal digits.";
              refusal =
                "gather.settleTimeoutMs must be less than {bound}: with the \
                 {graphWaitMs} milliseconds a gather can wait for the graph, \
                 it is to end before a held job is called stalled \
                 (heldJobStallMs, {heldJobStallMs})";
            };
          Own_boot_refusal
            {
              name = "service-account-unset";
              situation =
                "`XYNOLOG_OIDC_CLIENT_ID` or `XYNOLOG_OIDC_CLIENT_SECRET` is \
                 unset or empty: `{variable}` is the first of the two that is, \
                 in that order.";
              refusal =
                "{variable} is not set in the librarian's environment: a \
                 librarian signs in as a service account";
            };
          Own_boot_refusal
            {
              name = "secret-unset";
              situation =
                "A member of the document names a variable that is unset or \
                 empty: `{member}` is that member, `graph.passwordEnv`, \
                 `embedding.apiKeyEnv`, `vectors.tokenEnv`, \
                 `matcher.apiKeyEnv` or `gatherer.apiKeyEnv`.";
              refusal =
                "{member} names a variable that is not set in the librarian's \
                 environment";
            };
          Own_boot_refusal
            {
              name = "api-key-unnamed";
              situation =
                "An actor whose provider always takes a key \
                 (definitions/tables/inference/provider_keys.ml) names no \
                 variable for one by its `apiKeyEnv`: `{actor}` is the actor, \
                 `matcher` or `gatherer`, `{provider}` its provider, and \
                 `{refused}` definitions/tables/worker/messages.ml's `factory` \
                 row `key-required`.";
              refusal =
                "{actor}.apiKeyEnv is not stated, and {actor}.engine.provider \
                 is {provider}: {refused}";
            };
          Own_boot_refusal
            {
              name = "catalogue-refused";
              situation =
                "An actor whose client is made with what the model catalogue \
                 says of its model, where the file `modelCatalogue` names \
                 cannot be read or states nothing of the model: `{catalogue}` \
                 is `modelCatalogue`, `{actor}` the actor, `matcher` or \
                 `gatherer`, and `{refused}` \
                 definitions/tables/worker/messages.ml's `factory` row \
                 `catalogue-unreadable` or `catalogue-lacks-model`.";
              refusal =
                "modelCatalogue names {catalogue}, which does not serve the \
                 {actor}: {refused}";
            };
          Own_boot_refusal
            {
              name = "provider-unmade";
              situation =
                "An actor of a provider the implementation makes no client of: \
                 `{actor}` is the actor, `matcher` or `gatherer`, `{provider}` \
                 its provider, and `{refused}` \
                 definitions/tables/worker/messages.ml's `factory` row \
                 `not-made`.";
              refusal = "{actor}.engine.provider is {provider}: {refused}";
            };
        ];
    }
