open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_refresh

(* Where in its event a row finds what it names. *)
let way ?resource ?annotation ?conversation ?run () =
  Some { resource; annotation; conversation; run }

(* The row of an event of a conversation's log, which asks again for
   [refetches]. *)
let of_conversation ?run on refetches docs =
  On
    {
      on;
      when_ = None;
      reach = None;
      names = way ~conversation:"payload.conversationId" ?run ();
      carries = None;
      refetches = Some refetches;
      writes = None;
      removes = None;
      docs;
    }

let v =
  Author.table "client" "refresh" ~stamp
    {
      comment =
        "What a Xynolog client asks again for, and when. A client's live \
         queries answer from a cache (contract/CACHE-SEMANTICS.md); this table \
         says what each event on the bus, and the reopening of a dropped \
         stream, does to it. `queries` names the live queries: the operation \
         of the registry each one `asks`, or the GET of the gateway's API it \
         `reads` when its answer grows with a document, and what one is kept \
         `per` (a resource, an annotation, a set of filters, a resource and a \
         set of filters, a conversation, or a conversation's run; absent, the \
         knowledge base has one). Each one's `value` is the schema of what its \
         cache holds for a key: a component, or a member within one, named \
         member by member (`#/properties/…`). What a query shows may be a view \
         of its value: `annotations` shows its value's annotations, and \
         `engines` each engine joined with the limits reported for it. A query \
         marked `persisted` is one whose answers a client keeps across its \
         lives, for the person signed in, under its name \
         (definitions/tables/session/stored.ml, `cacheKeyPrefix`), each kept \
         value its `value`; every other is held in memory alone. A persisted \
         query's `value` is a component, or a member that is all the component \
         holding it requires, so that a value kept by one client is held to \
         the component when another reads it back. Every SDK's type for each \
         query's value is generated from `value`, or held to it by a test. \
         `refresh` has a row per trigger: `on`, a channel of \
         definitions/tables/bus/registry.ml; or `stream`, what befalls the \
         stream itself: `reopened`, the stream open again after a drop (never \
         after a handoff, which misses nothing), or `unreadable`, an event on \
         one of the table's channels that cannot be read. A row `refetches` \
         queries (asks again, keeping the value shown meanwhile), `writes` \
         those whose new value the event itself carries, and `removes` those \
         whose entity the event says is gone, which then fail as \
         `bus.not-found`. `reach` says which keys: `subject`, the resource the \
         event names, with each set of filters the client holds it by, and, of \
         that resource's annotations, the one it names, or each the client \
         holds when it names none; likewise the conversation the event names \
         and, of its runs, the one it names, or each the client holds when it \
         names none; or `held`, every key the client holds. `names` says where \
         in the event (the frame's payload) a `subject` row finds them: the \
         way to the `resource` (a ResourceId), to the `annotation` (an \
         AnnotationId), to the `conversation` (a ConversationId) and to the \
         `run` (a RunId), the names of the members it is within and its own \
         joined by dots, as a frame's refusal names a member. `carries` is the \
         way to the value the row `writes` (an Annotation). Written into \
         `annotations`, an annotation its list holds replaces the one of its \
         id where it is, and one its list lacks is added at the list's end and \
         `total` grows by one, so that the count the gateway answered with \
         stays the list's. A way names none where its member, or a member it \
         passes through, is absent or null. A member it passes through that is \
         present and is no object, the member it ends at present and not of \
         its type, and a frame its channel's reading refuses each make the \
         event `unreadable`, whose row applies in its place. `when` splits a \
         channel whose events come two ways: `enriched`, when the member its \
         `enriched` row `carries` is present and not null, and `unenriched` \
         otherwise. the consumer-owned generator holds every way to the schema \
         of its channel's events. A client acts only on keys it holds (B20). \
         conformance/sdk builds a live case from every row.";
      queries =
        [
          Asks
            {
              name = "resource";
              per = Some Resource;
              asks = "browse:resource-requested";
              persisted = Some ();
              value =
                { ref = Author.ref Definitions_schemas.Resource_descriptor.v };
              docs = "A resource's description.";
            };
          Reads
            {
              name = "annotations";
              per = Some Resource;
              reads = "GET /resources/{id}/annotations";
              persisted = Some ();
              value =
                {
                  ref =
                    Author.ref Definitions_schemas.Get_annotations_response.v;
                };
              docs = "The annotations of a resource.";
            };
          Asks
            {
              name = "annotation";
              per = Some Annotation;
              asks = "browse:annotation-requested";
              persisted = Some ();
              value = { ref = Author.ref Definitions_schemas.Annotation.v };
              docs = "One annotation.";
            };
          Asks
            {
              name = "events";
              per = Some Resource;
              asks = "browse:events-requested";
              persisted = None;
              value =
                {
                  ref =
                    Author.ref_at Definitions_schemas.Get_events_response.v
                      "/properties/events";
                };
              docs = "The recorded history of a resource.";
            };
          Asks
            {
              name = "referencedBy";
              per = Some Resource_filters;
              asks = "gather:referenced-by-requested";
              persisted = None;
              value =
                {
                  ref =
                    Author.ref Definitions_schemas.Get_referenced_by_response.v;
                };
              docs =
                "A page of what elsewhere refers to a resource, annotations \
                 and conversations, one per resource and set of filters asked \
                 for.";
            };
          Asks
            {
              name = "conversations";
              per = Some Filters;
              asks = "browse:conversations-requested";
              persisted = None;
              value =
                {
                  ref =
                    Author.ref Definitions_schemas.List_conversations_response.v;
                };
              docs =
                "A list of the knowledge base's conversations, one per set of \
                 filters asked for.";
            };
          Reads
            {
              name = "conversation";
              per = Some Conversation;
              reads = "GET /conversations/{conversationId}";
              persisted = None;
              value = { ref = Author.ref Definitions_schemas.Conversation.v };
              docs =
                "A conversation: its turns, and the runs over it with how each \
                 stands.";
            };
          Reads
            {
              name = "conversationRun";
              per = Some Conversation_run;
              reads = "GET /conversations/{conversationId}/runs/{runId}";
              persisted = None;
              value =
                {
                  ref = Author.ref Definitions_schemas.Conversation_run_detail.v;
                };
              docs =
                "A run of a model over a conversation, with each tool it \
                 called. No event says that it called one: whoever is running \
                 it knows, and the run is asked for again when it ends.";
            };
          Asks
            {
              name = "resources";
              per = Some Filters;
              asks = "browse:resources-requested";
              persisted = None;
              value =
                {
                  ref = Author.ref Definitions_schemas.List_resources_response.v;
                };
              docs =
                "A list of resources, one per set of filters asked for. It is \
                 a query's answer, kept fresh by what every client hears and \
                 by the events of the resources whose scope the client holds, \
                 and by nothing else: a resource archived, unarchived or \
                 retagged elsewhere, by someone else, does not refresh it.";
            };
          Asks
            {
              name = "matchedResources";
              per = Some Filters;
              asks = "match:resources-requested";
              persisted = None;
              value =
                {
                  ref =
                    Author.ref Definitions_schemas.Match_resources_response.v;
                };
              docs =
                "The resources a text search found, one per search and set of \
                 filters asked for. A query's answer like `resources`, and \
                 kept fresh by the same events and no others.";
            };
          Asks
            {
              name = "entityTypes";
              per = None;
              asks = "browse:entity-types-requested";
              persisted = Some ();
              value =
                {
                  ref =
                    Author.ref_at
                      Definitions_schemas.Get_entity_types_response.v
                      "/properties/entityTypes";
                };
              docs = "The knowledge base's entity types.";
            };
          Asks
            {
              name = "tagSchemas";
              per = None;
              asks = "browse:tag-schemas-requested";
              persisted = Some ();
              value =
                {
                  ref =
                    Author.ref_at Definitions_schemas.Get_tag_schemas_response.v
                      "/properties/tagSchemas";
                };
              docs = "The knowledge base's tag schemas.";
            };
          Asks
            {
              name = "engines";
              per = None;
              asks = "browse:engines-requested";
              persisted = None;
              value =
                {
                  ref =
                    Author.ref_at Definitions_schemas.Browse_engines_result.v
                      "/properties/response/properties/engines";
                };
              docs =
                "The knowledge base's engines, joined with the limits each \
                 inference key holder reports: asking again asks every \
                 `<flow>:limits-requested` operation of the registry again \
                 too.";
            };
        ];
      refresh =
        [
          Stream
            {
              stream = Reopened;
              reach = Some Held;
              refetches =
                Some
                  [
                    "resources";
                    "matchedResources";
                    "resource";
                    "conversations";
                    "conversation";
                    "conversationRun";
                    "entityTypes";
                    "tagSchemas";
                    "engines";
                  ];
              docs =
                "The stream is open again after a drop. Events every client \
                 hears carry no position, so the ones published meanwhile are \
                 lost and nothing replays them: the client asks again for \
                 everything they feed. What a resource's own scope feeds needs \
                 nothing here: its events are replayed from where the client \
                 left off, or `bus:resume-gap` says they could not be.";
            };
          Stream
            {
              stream = Unreadable;
              reach = Some Held;
              refetches =
                Some
                  [
                    "resource";
                    "annotations";
                    "annotation";
                    "events";
                    "referencedBy";
                    "conversations";
                    "conversation";
                    "conversationRun";
                    "resources";
                    "matchedResources";
                    "entityTypes";
                    "tagSchemas";
                    "engines";
                  ];
              docs =
                "A frame on a channel of this table that its reading refuses, \
                 or one a member of which the row names is present and is not \
                 what it names: something changed and nothing says what, so \
                 every key held is asked for again, as after a gap.";
            };
          On
            {
              on = "bus:resume-gap";
              when_ = None;
              reach = None;
              names = way ~resource:"scope" ();
              carries = None;
              refetches =
                Some
                  [
                    "annotations";
                    "annotation";
                    "resource";
                    "events";
                    "referencedBy";
                  ];
              writes = None;
              removes = None;
              docs =
                "The gateway could not replay what a scope missed, or the \
                 stream carries the scope for the first time and something may \
                 have been recorded before it did: everything held of that \
                 resource, and of its annotations, is asked for again.";
            };
          On
            {
              on = "mark:added";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "annotations"; "events" ];
              writes = None;
              removes = None;
              docs = "An annotation was added to the resource.";
            };
          On
            {
              on = "mark:removed";
              when_ = None;
              reach = None;
              names =
                way ~resource:"resourceId" ~annotation:"payload.annotationId" ();
              carries = None;
              refetches = Some [ "annotations"; "events" ];
              writes = None;
              removes = Some [ "annotation" ];
              docs = "An annotation was removed from the resource.";
            };
          On
            {
              on = "mark:delete-ok";
              when_ = None;
              reach = None;
              names = way ~annotation:"response.annotationId" ();
              carries = None;
              refetches = None;
              writes = None;
              removes = Some [ "annotation" ];
              docs =
                "The reply to this client's own deletion: the annotation is \
                 gone whether or not the client holds the scope that would \
                 tell it so.";
            };
          On
            {
              on = "mark:body-updated";
              when_ = Some Enriched;
              reach = None;
              names = way ~resource:"resourceId" ~annotation:"annotation.id" ();
              carries = Some "annotation";
              refetches = Some [ "events" ];
              writes = Some [ "annotations"; "annotation" ];
              removes = None;
              docs =
                "An annotation's body changed, and the event carries the \
                 annotation as it now is.";
            };
          On
            {
              on = "mark:body-updated";
              when_ = Some Unenriched;
              reach = None;
              names =
                way ~resource:"resourceId" ~annotation:"payload.annotationId" ();
              carries = None;
              refetches = Some [ "annotations"; "annotation"; "events" ];
              writes = None;
              removes = None;
              docs =
                "An annotation's body changed, and the event could not say \
                 what it now is.";
            };
          On
            {
              on = "mark:entity-tag-added";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "annotations"; "resource"; "events" ];
              writes = None;
              removes = None;
              docs = "An entity tag was added to the resource.";
            };
          On
            {
              on = "mark:entity-tag-removed";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "annotations"; "resource"; "events" ];
              writes = None;
              removes = None;
              docs = "An entity tag was removed from the resource.";
            };
          On
            {
              on = "mark:archived";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs =
                "The resource was archived, which its description states and \
                 lists filter on.";
            };
          On
            {
              on = "mark:unarchived";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs = "The resource was unarchived.";
            };
          On
            {
              on = "yield:created";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs = "A resource was created.";
            };
          On
            {
              on = "yield:updated";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs = "A resource was updated.";
            };
          On
            {
              on = "yield:cloned";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs = "A resource was created as a clone.";
            };
          On
            {
              on = "yield:moved";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs = "A resource was renamed or moved.";
            };
          On
            {
              on = "yield:representation-added";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs =
                "A representation was added to the resource, which its \
                 description lists.";
            };
          On
            {
              on = "yield:representation-removed";
              when_ = None;
              reach = None;
              names = way ~resource:"resourceId" ();
              carries = None;
              refetches = Some [ "resource"; "resources"; "matchedResources" ];
              writes = None;
              removes = None;
              docs = "A representation was removed from the resource.";
            };
          of_conversation "yield:turn-added" ~run:"payload.runId"
            [ "conversations"; "conversation"; "conversationRun" ]
            "A turn joined the conversation, which may be its first. It ends \
             the run that made it, when one did.";
          of_conversation "mark:conversation-named"
            [ "conversations"; "conversation" ]
            "The conversation was named.";
          of_conversation "conversation:run-started" ~run:"payload.runId"
            [ "conversation"; "conversationRun" ]
            "A model is being given the conversation to answer. A list of \
             conversations says nothing of runs.";
          of_conversation "conversation:run-ended" ~run:"payload.runId"
            [ "conversation"; "conversationRun" ]
            "A run ended with no answer.";
          On
            {
              on = "frame:entity-type-added";
              when_ = None;
              reach = None;
              names = None;
              carries = None;
              refetches = Some [ "entityTypes" ];
              writes = None;
              removes = None;
              docs = "An entity type was added to the knowledge base.";
            };
          On
            {
              on = "frame:tag-schema-added";
              when_ = None;
              reach = None;
              names = None;
              carries = None;
              refetches = Some [ "tagSchemas" ];
              writes = None;
              removes = None;
              docs = "A tag schema was added to the knowledge base.";
            };
        ];
    }
