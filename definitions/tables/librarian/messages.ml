open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_messages

(* The row of a [which] the graph is behind the record on: a resource of that
   kind described from its view. *)
let from_views name ~which ~when_ ~message =
  {
    name;
    level = Info;
    situation =
      when_ ^ " that had " ^ which
      ^ " the graph does not hold, or could not read, and the views do, so \
         that each is described from its view: `{count}` is how many, in \
         decimal digits.";
    message;
    fields = [ ("count", "{count}") ];
    carries = [];
  }

let v =
  Author.table "librarian" "messages" ~stamp
    {
      comment =
        "The words of a Librarian's refusals to start on its document or its \
         environment (LIBRARIAN.md § Settings), and of the messages it logs \
         that a reader of its output relies on, word for word. A text's \
         `{name}` is filled as the row's `situation` says, and nothing else in \
         it varies. `boot` is each such refusal, written in \
         definitions/tables/service_environment/boot_refusals.ml's `line`, \
         once, to stderr, before the service exits with that table's \
         `exitCode`: a row that names `bootRefusal` is that table's refusal of \
         that name, its `{service}` `librarian` and its `{schema}` \
         `LibrarianConfig`; any other row is the Librarian's own. A refusal \
         names the member of the document that is refused, and never a \
         variable the document names: a secret written where its variable's \
         name belongs is a value found in the document. `failures` is each \
         failure of a request that is the Librarian's own, as its `message`, \
         on the request's failure channel. `logged` is each such message of \
         its own it logs, at its `level`, with the facts named in `fields`, \
         each of the form given, and the facts named in `carries` beside them. \
         What other services log too is stated once for all of them: \
         `confirmed` in definitions/tables/service_telemetry/messages.ml, and \
         what a driver of a model and a limits answer log in \
         definitions/tables/worker/messages.ml.";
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
              situation = "The document is not a LibrarianConfig.";
              boot_refusal = "invalid";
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
                 cannot be read, states nothing of the model, or names a least \
                 reasoning effort the provider has no level for: `{catalogue}` \
                 is `modelCatalogue`, `{actor}` the actor, `matcher` or \
                 `gatherer`, and `{refused}` \
                 definitions/tables/worker/messages.ml's `factory` row \
                 `catalogue-unreadable`, `catalogue-lacks-model` or \
                 `effort-unsendable`.";
              refusal =
                "modelCatalogue names {catalogue}, which does not serve the \
                 {actor}: {refused}";
            };
          Own_boot_refusal
            {
              name = "provider-unmade";
              situation =
                "An actor of a provider the implementation makes no client of, \
                 or can make none of: `{actor}` is the actor, `matcher` or \
                 `gatherer`, `{provider}` its provider, and `{refused}` \
                 definitions/tables/worker/messages.ml's `factory` row \
                 `not-made` or `unready`.";
              refusal = "{actor}.engine.provider is {provider}: {refused}";
            };
          Own_boot_refusal
            {
              name = "schema-unheld";
              situation =
                "An actor whose model's provider says that it does not hold a \
                 reply to a schema, or does not say that it does (LIBRARIAN.md \
                 § Boot): `{actor}` is the actor, `matcher` or `gatherer`, \
                 `{model}` its model, and `{refused}` \
                 definitions/tables/worker/messages.ml's `errors` row \
                 `no-structured-outputs` or `catalogue-no-structured-outputs`.";
              refusal = "{actor}.engine.model is {model}: {refused}";
            };
        ];
      failures =
        [
          {
            name = "busy";
            situation =
              "A request that arrives while as many of its channel wait as \
               definitions/tables/librarian/places.ml lets wait: `{channel}` \
               is the channel, and `{waiting}` how many wait, in decimal \
               digits.";
            message =
              "The librarian is busy: {waiting} requests on {channel} already \
               wait to be answered. Ask again later";
          };
        ];
      logged =
        [
          {
            name = "schema-unanswered";
            level = Warn;
            situation =
              "An actor whose model's provider did not say, within \
               `inferenceSchemaTimeoutMs` of \
               definitions/tables/client/timing.ml, whether the model holds a \
               reply to a schema, or failed to (LIBRARIAN.md § Boot): \
               `{actor}` is the actor, `matcher` or `gatherer`, and `{model}` \
               its model. `error` says why.";
            message =
              "Not known whether a model holds a reply to a schema: the \
               Librarian starts without knowing";
            fields = [ ("actor", "{actor}"); ("model", "{model}") ];
            carries = [ "error" ];
          };
          {
            name = "request-malformed";
            level = Error;
            situation =
              "A request whose payload is not its channel's (LIBRARIAN.md § \
               What it answers), answered or not: `{channel}` is the channel, \
               and `{fault}` the frame's first fault, in the words of \
               definitions/tables/client/fault_words.ml.";
            message = "A request that is not its channel's was not handled";
            fields = [ ("channel", "{channel}"); ("fault", "{fault}") ];
            carries = [];
          };
          {
            name = "signal-malformed";
            level = Error;
            situation =
              "A signal it follows (definitions/tables/librarian/followed.ml) \
               whose payload is not its channel's: `{channel}` is the channel, \
               and `{fault}` the frame's first fault, in the words of \
               definitions/tables/client/fault_words.ml.";
            message = "A signal that is not its channel's was passed by";
            fields = [ ("channel", "{channel}"); ("fault", "{fault}") ];
            carries = [];
          };
          {
            name = "view-unread";
            level = Warn;
            situation =
              "A view that only adds to an answer and cannot be read \
               (LIBRARIAN.md § What a failed read does): `{resourceId}` is the \
               resource it is the view of. `error` says why.";
            message =
              "A resource's view could not be read: the answer is made without \
               it";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [ "error" ];
          };
          {
            name = "profiles-unread";
            level = Warn;
            situation =
              "A reply whose principals are to be named, where the profiles of \
               those it mentions cannot be read (LIBRARIAN.md § Names). \
               `error` says why.";
            message = "Profiles projection unreadable: this reply names no one";
            fields = [];
            carries = [ "error" ];
          };
          {
            name = "preview-unread";
            level = Warn;
            situation =
              "A resource of a lexical page whose bytes, which are its text, \
               cannot be read or decoded (LIBRARIAN.md § Text search): \
               `{resourceId}` is the resource. `error` says why.";
            message =
              "A resource's text could not be read: it is found without a \
               preview";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [ "error" ];
          };
          {
            name = "reply-unsent";
            level = Error;
            situation =
              "A reply that cannot be sent, once the transport gives up \
               (LIBRARIAN.md § Order): `{channel}` is the channel of the \
               request. `correlationId` is the request's, and `error` says \
               why.";
            message = "A reply could not be sent";
            fields = [ ("channel", "{channel}") ];
            carries = [ "correlationId"; "error" ];
          };
          {
            name = "failure-unsent";
            level = Error;
            situation =
              "The failure that tells whoever asked of a `reply-unsent`, where \
               it cannot be sent either: `{channel}` is the channel of the \
               request. `correlationId` is the request's, and `error` says \
               why.";
            message = "Nor was the failure that says so";
            fields = [ ("channel", "{channel}") ];
            carries = [ "correlationId"; "error" ];
          };
          {
            name = "search-without-vectors";
            level = Warn;
            situation =
              "A reference search whose embedding or whose read of the vector \
               index failed (LIBRARIAN.md § Reference search). `error` says \
               why.";
            message = "Vector search failed, falling back to structural search";
            fields = [];
            carries = [ "error" ];
          };
          {
            name = "search-without-scores";
            level = Warn;
            situation =
              "A reference search whose model gave no scores (LIBRARIAN.md § \
               Reference search). `error` says why.";
            message =
              "Inference semantic scoring failed, using structural scores only";
            fields = [];
            carries = [ "error" ];
          };
          from_views "neighbours-from-views" ~which:"neighbours"
            ~when_:"A reference search (LIBRARIAN.md § Reference search)"
            ~message:"[graph lag] neighborhood candidates hydrated from view";
          from_views "vector-hits-from-views"
            ~which:"resources the vector index answered"
            ~when_:"A reference search (LIBRARIAN.md § Reference search)"
            ~message:"[graph lag] semantic candidates hydrated from view";
          from_views "text-hits-from-views" ~which:"resources on its page"
            ~when_:
              "A text search answered by meaning (LIBRARIAN.md § Text search)"
            ~message:"[graph lag] text search hits hydrated from view";
          {
            name = "text-scores";
            level = Debug;
            situation =
              "A text search the vector index answered (LIBRARIAN.md § Text \
               search): `{chunkHits}` is how many chunks it answered, \
               `{resources}` how many resources they are of, and \
               `{aboveFloor}` and `{belowFloor}` how many of those are kept \
               and are not, each in decimal digits. `topScore` and \
               `bottomScore` are the highest and the lowest score of those \
               resources, each null where there are none, and `floor` the \
               semantic floor: three numbers.";
            message = "Semantic score distribution of a text search";
            fields =
              [
                ("chunkHits", "{chunkHits}");
                ("resources", "{resources}");
                ("aboveFloor", "{aboveFloor}");
                ("belowFloor", "{belowFloor}");
              ];
            carries = [ "topScore"; "bottomScore"; "floor" ];
          };
          {
            name = "text-unanswered-by-meaning";
            level = Warn;
            situation =
              "A text search whose embedding or whose read of the vector index \
               failed (LIBRARIAN.md § Text search). `reason` says why.";
            message =
              "A text search could not be answered by meaning, and is answered \
               as finding nothing";
            fields = [];
            carries = [ "reason" ];
          };
          {
            name = "graph-behind";
            level = Warn;
            situation =
              "A gather of a resource the views hold, and the graph did not \
               come to hold within the wait for it (LIBRARIAN.md § The two \
               waits): `{resourceId}` is the resource, and `{lastSequence}` \
               the sequence number its view states, in decimal digits.";
            message =
              "Gather degraded: the graph did not come to hold a resource its \
               view holds";
            fields =
              [
                ("resourceId", "{resourceId}");
                ("lastSequence", "{lastSequence}");
              ];
            carries = [];
          };
          {
            name = "index-unsettled";
            level = Warn;
            situation =
              "A gather of a resource whose bytes the Smelter decided nothing \
               of within the settle bound (LIBRARIAN.md § The two waits): \
               `{resourceId}` is the resource.";
            message =
              "Gather degraded: no similar passages, the vector index did not \
               settle within the bound";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [];
          };
          {
            name = "citations-sought";
            level = Debug;
            situation =
              "A request for what refers to a resource, before anything is \
               read (LIBRARIAN.md § What refers to a resource): `{resourceId}` \
               is the resource, and `{motivation}` the motivation the request \
               names, or `all` where it names none.";
            message = "Looking for annotations referencing resource";
            fields =
              [ ("resourceId", "{resourceId}"); ("motivation", "{motivation}") ];
            carries = [];
          };
          {
            name = "citing-from-view";
            level = Info;
            situation =
              "A resource a page's annotations are on (LIBRARIAN.md § What \
               refers to a resource) that the graph does not hold, or could \
               not read, and the views do: `{resourceId}` is the resource.";
            message =
              "A citing resource was read from its view: the graph does not \
               hold it";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [];
          };
          {
            name = "citing-undescribed";
            level = Warn;
            situation =
              "A resource a page's annotations are on that neither the graph \
               nor a view that can be read describes, so that its entries \
               state no name (LIBRARIAN.md § What refers to a resource): \
               `{resourceId}` is the resource. Where its view could not be \
               read, `view-unread` is logged too.";
            message = "Referenced resource not found in graph or view";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [];
          };
          {
            name = "conversations-untitled";
            level = Warn;
            situation =
              "What a page's conversations are called could not be read from \
               the Archivist, so that their entries state no title \
               (LIBRARIAN.md § What refers to a resource): `{resourceId}` is \
               the resource they refer to. `error` says why.";
            message =
              "Conversation titles unread: a page's conversations are answered \
               without";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [ "error" ];
          };
        ];
    }
