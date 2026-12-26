open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Bus_registry

(* The streams of the record, each as an event in it names it. *)

let resource = { kind = Resource; named_by = Some "/resourceId" }
let vocabulary = { kind = Vocabulary; named_by = None }
let principal = { kind = Principal; named_by = Some "/userId" }

let conversation =
  { kind = Conversation; named_by = Some "/payload/conversationId" }

let v =
  Author.table "bus" "registry" ~stamp
    {
      comment =
        "The Xynolog event bus: channels, their payloads, and the \
         request/reply operations. Every SDK's channel table is generated from \
         this table, which is written in protocol's \
         definitions/tables/bus/registry.ml: `make generate` in sdk runs the \
         consumer-owned generator that writes every SDK's. Payload schemas \
         themselves live in the OpenAPI components; `validate` names the one a \
         channel carries on the wire. A channel's delivery class (positioned, \
         correlated or passing: what a subscriber is promised when its stream \
         drops) is not stated here: the consumer-owned generator derives it \
         from `operations`, `audience` and which channels are events of the \
         record. Its prose is plain text in no language's shape, which each \
         generator lays out for its own language: a docs entry is `lead`, the \
         blocks written before the entry (\"\" where the listing breaks, a \
         `section`, a `comment`, or a `doc` of the entry itself), and \
         `trailing`, a note after it on its line; prose is a list of \
         paragraphs, each a text or a list of `items`. The compiler in \
         compiler/ holds it to that.";
      channel_order =
        {
          event_map =
            [
              "yield:created";
              "yield:cloned";
              "yield:updated";
              "yield:moved";
              "yield:representation-added";
              "yield:representation-removed";
              "yield:turn-added";
              "yield:create";
              "yield:clone-persist";
              "yield:update";
              "yield:clone";
              "yield:clone-token-requested";
              "yield:clone-resource-requested";
              "yield:clone-create";
              "yield:create-ok";
              "yield:create-failed";
              "yield:clone-persist-ok";
              "yield:clone-persist-failed";
              "yield:update-ok";
              "yield:update-failed";
              "yield:clone-token-generated";
              "yield:clone-token-failed";
              "yield:clone-resource-result";
              "yield:clone-resource-failed";
              "yield:clone-created";
              "yield:clone-create-failed";
              "yield:add-turn";
              "yield:add-turn-ok";
              "yield:add-turn-failed";
              "mark:added";
              "mark:removed";
              "mark:body-updated";
              "mark:entity-tag-added";
              "mark:entity-tag-removed";
              "mark:archived";
              "mark:unarchived";
              "mark:conversation-named";
              "mark:create-request";
              "mark:delete";
              "mark:update-body";
              "mark:archive";
              "mark:unarchive";
              "mark:update-entity-types";
              "mark:create-ok";
              "mark:create-failed";
              "mark:commit";
              "mark:commit-ok";
              "mark:commit-failed";
              "mark:delete-ok";
              "mark:delete-failed";
              "mark:archive-ok";
              "mark:archive-failed";
              "mark:unarchive-ok";
              "mark:unarchive-failed";
              "mark:update-entity-types-ok";
              "mark:update-entity-types-failed";
              "mark:name-conversation";
              "mark:name-conversation-ok";
              "mark:name-conversation-failed";
              "mark:body-update-failed";
              "mark:requested";
              "mark:submit";
              "mark:delegate-timeout";
              "mark:create-error";
              "mark:delete-error";
              "bind:body-error";
              "frame:entity-type-added";
              "frame:tag-schema-added";
              "frame:add-entity-type";
              "frame:add-tag-schema";
              "frame:entity-type-add-ok";
              "frame:entity-type-add-failed";
              "frame:tag-schema-add-ok";
              "frame:tag-schema-add-failed";
              "principal:profiled";
              "principal:profile";
              "bind:initiate";
              "bind:update-body";
              "bind:body-updated";
              "bind:body-update-failed";
              "match:search-requested";
              "match:search-results";
              "match:search-failed";
              "match:resources-requested";
              "match:resources-result";
              "match:resources-failed";
              "match:limits-requested";
              "match:limits-result";
              "match:limits-failed";
              "gather:requested";
              "gather:complete";
              "gather:failed";
              "gather:resource-requested";
              "gather:resource-complete";
              "gather:resource-failed";
              "gather:summary-requested";
              "gather:summary-result";
              "gather:summary-failed";
              "gather:referenced-by-requested";
              "gather:referenced-by-result";
              "gather:referenced-by-failed";
              "gather:limits-requested";
              "gather:limits-result";
              "gather:limits-failed";
              "browse:resource-requested";
              "browse:resource-result";
              "browse:resource-failed";
              "browse:resources-requested";
              "browse:resources-result";
              "browse:resources-failed";
              "browse:annotation-requested";
              "browse:annotation-result";
              "browse:annotation-failed";
              "browse:events-requested";
              "browse:events-result";
              "browse:events-failed";
              "browse:annotation-history-requested";
              "browse:annotation-history-result";
              "browse:annotation-history-failed";
              "browse:entity-types-requested";
              "browse:entity-types-result";
              "browse:entity-types-failed";
              "browse:tag-schemas-requested";
              "browse:tag-schemas-result";
              "browse:tag-schemas-failed";
              "browse:engines-requested";
              "browse:engines-result";
              "browse:engines-failed";
              "browse:profiles-requested";
              "browse:profiles-result";
              "browse:profiles-failed";
              "browse:kb-requested";
              "browse:kb-result";
              "browse:kb-failed";
              "browse:directory-requested";
              "browse:directory-result";
              "browse:directory-failed";
              "browse:conversations-requested";
              "browse:conversations-result";
              "browse:conversations-failed";
              "browse:click";
              "browse:resource-open";
              "browse:resource-viewed";
              "browse:entity-type-clicked";
              "panel:toggle";
              "panel:open";
              "panel:close";
              "shell:sidebar-toggle";
              "tabs:close";
              "tabs:reorder";
              "nav:link-clicked";
              "nav:push";
              "nav:external";
              "beckon:hover";
              "beckon:focus";
              "beckon:sparkle";
              "job:started";
              "job:assigned";
              "job:cancel-accepted";
              "job:released";
              "job:completed";
              "job:failed";
              "job:cancelled";
              "job:start";
              "job:assign";
              "job:append";
              "job:append-ok";
              "job:append-failed";
              "job:report-progress";
              "job:complete";
              "job:fail";
              "job:checkpoint";
              "job:queued";
              "job:cancel-requested";
              "job:cancel";
              "job:conclude";
              "job:announce";
              "job:limits-requested";
              "job:limits-result";
              "job:limits-failed";
              "job:status-requested";
              "job:list-requested";
              "job:create";
              "job:ask";
              "job:claim";
              "job:status-result";
              "job:status-failed";
              "job:list-result";
              "job:list-failed";
              "job:created";
              "job:create-failed";
              "job:ask-ok";
              "job:ask-failed";
              "job:claimed";
              "job:claim-failed";
              "job:cancel-ok";
              "job:cancel-failed";
              "conversation:run-started";
              "conversation:tools-called";
              "conversation:tool-returned";
              "conversation:run-ended";
              "conversation:start-run";
              "conversation:start-run-ok";
              "conversation:start-run-failed";
              "conversation:call-tools";
              "conversation:call-tools-ok";
              "conversation:call-tools-failed";
              "conversation:return-tool";
              "conversation:return-tool-ok";
              "conversation:return-tool-failed";
              "conversation:end-run";
              "conversation:end-run-ok";
              "conversation:end-run-failed";
              "weave:applied";
              "smelt:settled";
              "weave:rebuild";
              "weave:rebuild-ok";
              "weave:rebuild-failed";
              "settings:theme-changed";
              "settings:line-numbers-toggled";
              "settings:locale-changed";
              "settings:hover-delay-changed";
              "bus:resume-gap";
              "session:joined";
              "session:left";
            ];
          schemas =
            [
              "yield:created";
              "yield:cloned";
              "yield:updated";
              "yield:moved";
              "yield:representation-added";
              "yield:representation-removed";
              "yield:turn-added";
              "yield:create";
              "yield:clone-persist";
              "yield:update";
              "yield:clone";
              "yield:clone-token-requested";
              "yield:clone-resource-requested";
              "yield:clone-create";
              "yield:create-ok";
              "yield:create-failed";
              "yield:clone-persist-ok";
              "yield:clone-persist-failed";
              "yield:update-ok";
              "yield:update-failed";
              "yield:clone-token-generated";
              "yield:clone-token-failed";
              "yield:clone-resource-result";
              "yield:clone-resource-failed";
              "yield:clone-created";
              "yield:clone-create-failed";
              "yield:add-turn";
              "yield:add-turn-ok";
              "yield:add-turn-failed";
              "mark:added";
              "mark:removed";
              "mark:body-updated";
              "mark:entity-tag-added";
              "mark:entity-tag-removed";
              "frame:entity-type-added";
              "frame:tag-schema-added";
              "mark:archived";
              "mark:unarchived";
              "mark:conversation-named";
              "mark:create-request";
              "mark:delete";
              "mark:update-body";
              "mark:archive";
              "mark:unarchive";
              "mark:update-entity-types";
              "frame:add-entity-type";
              "frame:add-tag-schema";
              "mark:create-ok";
              "mark:create-failed";
              "mark:commit";
              "mark:commit-ok";
              "mark:commit-failed";
              "mark:delete-ok";
              "mark:delete-failed";
              "mark:archive-ok";
              "mark:archive-failed";
              "mark:unarchive-ok";
              "mark:unarchive-failed";
              "mark:update-entity-types-ok";
              "mark:update-entity-types-failed";
              "mark:name-conversation";
              "mark:name-conversation-ok";
              "mark:name-conversation-failed";
              "mark:body-update-failed";
              "frame:entity-type-add-ok";
              "frame:entity-type-add-failed";
              "frame:tag-schema-add-ok";
              "frame:tag-schema-add-failed";
              "principal:profiled";
              "principal:profile";
              "mark:requested";
              "mark:submit";
              "mark:delegate-timeout";
              "mark:create-error";
              "mark:delete-error";
              "bind:body-error";
              "bind:initiate";
              "bind:update-body";
              "bind:body-updated";
              "bind:body-update-failed";
              "match:search-requested";
              "match:search-results";
              "match:search-failed";
              "match:resources-requested";
              "match:resources-result";
              "match:resources-failed";
              "match:limits-requested";
              "match:limits-result";
              "match:limits-failed";
              "gather:requested";
              "gather:complete";
              "gather:failed";
              "gather:resource-requested";
              "gather:resource-complete";
              "gather:resource-failed";
              "gather:summary-requested";
              "gather:summary-result";
              "gather:summary-failed";
              "gather:referenced-by-requested";
              "gather:referenced-by-result";
              "gather:referenced-by-failed";
              "gather:limits-requested";
              "gather:limits-result";
              "gather:limits-failed";
              "browse:resource-requested";
              "browse:resource-result";
              "browse:resource-failed";
              "browse:resources-requested";
              "browse:resources-result";
              "browse:resources-failed";
              "browse:annotation-requested";
              "browse:annotation-result";
              "browse:annotation-failed";
              "browse:events-requested";
              "browse:events-result";
              "browse:events-failed";
              "browse:annotation-history-requested";
              "browse:annotation-history-result";
              "browse:annotation-history-failed";
              "browse:entity-types-requested";
              "browse:entity-types-result";
              "browse:entity-types-failed";
              "browse:tag-schemas-requested";
              "browse:tag-schemas-result";
              "browse:tag-schemas-failed";
              "browse:engines-requested";
              "browse:engines-result";
              "browse:engines-failed";
              "browse:profiles-requested";
              "browse:profiles-result";
              "browse:profiles-failed";
              "browse:kb-requested";
              "browse:kb-result";
              "browse:kb-failed";
              "browse:directory-requested";
              "browse:directory-result";
              "browse:directory-failed";
              "browse:conversations-requested";
              "browse:conversations-result";
              "browse:conversations-failed";
              "browse:click";
              "browse:resource-open";
              "browse:resource-viewed";
              "browse:entity-type-clicked";
              "panel:toggle";
              "panel:open";
              "panel:close";
              "shell:sidebar-toggle";
              "tabs:close";
              "tabs:reorder";
              "nav:link-clicked";
              "nav:push";
              "nav:external";
              "beckon:hover";
              "beckon:focus";
              "beckon:sparkle";
              "job:started";
              "job:assigned";
              "job:cancel-accepted";
              "job:released";
              "job:completed";
              "job:failed";
              "job:cancelled";
              "job:start";
              "job:assign";
              "job:append";
              "job:append-ok";
              "job:append-failed";
              "job:report-progress";
              "job:complete";
              "job:fail";
              "job:checkpoint";
              "job:queued";
              "job:cancel-requested";
              "job:cancel";
              "job:conclude";
              "job:announce";
              "job:limits-requested";
              "job:limits-result";
              "job:limits-failed";
              "job:status-requested";
              "job:list-requested";
              "job:create";
              "job:ask";
              "job:claim";
              "job:status-result";
              "job:status-failed";
              "job:list-result";
              "job:list-failed";
              "job:created";
              "job:create-failed";
              "job:ask-ok";
              "job:ask-failed";
              "job:claimed";
              "job:claim-failed";
              "job:cancel-ok";
              "job:cancel-failed";
              "conversation:run-started";
              "conversation:tools-called";
              "conversation:tool-returned";
              "conversation:run-ended";
              "conversation:start-run";
              "conversation:start-run-ok";
              "conversation:start-run-failed";
              "conversation:call-tools";
              "conversation:call-tools-ok";
              "conversation:call-tools-failed";
              "conversation:return-tool";
              "conversation:return-tool-ok";
              "conversation:return-tool-failed";
              "conversation:end-run";
              "conversation:end-run-ok";
              "conversation:end-run-failed";
              "settings:theme-changed";
              "settings:line-numbers-toggled";
              "settings:locale-changed";
              "settings:hover-delay-changed";
              "weave:applied";
              "smelt:settled";
              "weave:rebuild";
              "weave:rebuild-ok";
              "weave:rebuild-failed";
              "bus:resume-gap";
              "session:joined";
              "session:left";
            ];
        };
      channels =
        [
          Stored_event
            {
              channel = "yield:created";
              event = "yield:created";
              payload = "ResourceCreatedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs =
                {
                  lead =
                    [
                      Section
                        {
                          section =
                            "YIELD FLOW — resource creation, update, move, \
                             clone";
                        };
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Domain events (branded — system of record)";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ Section { section = "YIELD FLOW" } ];
                  trailing = "StoredEvent";
                };
            };
          Stored_event
            {
              channel = "yield:cloned";
              event = "yield:cloned";
              payload = "ResourceClonedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:updated";
              event = "yield:updated";
              payload = "ResourceUpdatedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:moved";
              event = "yield:moved";
              payload = "ResourceMovedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:representation-added";
              event = "yield:representation-added";
              payload = "RepresentationAddedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:representation-removed";
              event = "yield:representation-removed";
              payload = "RepresentationRemovedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:turn-added";
              event = "yield:turn-added";
              payload = "TurnAddedPayload";
              enriched = None;
              stream = conversation;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:create";
              schema = "YieldCreateCommand";
              validate = Some "YieldCreateCommand";
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Generation lifecycle flows through the \
                                 unified job:* family (job:start, \
                                 job:report-progress, job:complete, job:fail).";
                            ];
                        };
                      String;
                      Comment { comment = [ String "Commands" ] };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-persist";
              schema = "YieldClonePersistCommand";
              validate = Some "YieldClonePersistCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:update";
              schema = "YieldUpdateCommand";
              validate = Some "YieldUpdateCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Void
            {
              channel = "yield:clone";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Schema
            {
              channel = "yield:clone-token-requested";
              schema = "YieldCloneTokenRequest";
              validate = Some "YieldCloneTokenRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-resource-requested";
              schema = "YieldCloneResourceRequest";
              validate = Some "YieldCloneResourceRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-create";
              schema = "YieldCloneCreateCommand";
              validate = Some "YieldCloneCreateCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:create-ok";
              schema = "YieldCreateOk";
              validate = Some "YieldCreateOk";
              docs =
                {
                  lead =
                    [
                      String; Comment { comment = [ String "Command results" ] };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:create-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-persist-ok";
              schema = "YieldClonePersistOk";
              validate = Some "YieldClonePersistOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-persist-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "yield:update-ok";
              schema = "YieldUpdateOk";
              validate = Some "YieldUpdateOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:update-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Envelope
            {
              channel = "yield:clone-token-generated";
              schema = "CloneResourceWithTokenResponse";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs =
                {
                  lead = [];
                  trailing = "{ response: CloneResourceWithTokenResponse }";
                };
            };
          Schema
            {
              channel = "yield:clone-token-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Envelope
            {
              channel = "yield:clone-resource-result";
              schema = "GetResourceByTokenResponse";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs =
                {
                  lead = [];
                  trailing = "{ response: GetResourceByTokenResponse }";
                };
            };
          Schema
            {
              channel = "yield:clone-resource-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "yield:clone-created";
              schema = "YieldCloneCreated";
              validate = Some "YieldCloneCreated";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-create-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "yield:add-turn";
              schema = "YieldAddTurnCommand";
              validate = Some "YieldAddTurnCommand";
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "A turn whose message is a resource already \
                                 there. One whose message is not there yet is \
                                 uploaded with it, over HTTP.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "yield:add-turn-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:add-turn-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:added";
              event = "mark:added";
              payload = "AnnotationAddedPayload";
              enriched = Some ();
              stream = resource;
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "MARK FLOW — annotation CRUD, delegated \
                             annotation, resource lifecycle";
                        };
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Domain events (branded — system of record)";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "MARK FLOW" } ];
                  trailing = "StoredEvent";
                };
            };
          Stored_event
            {
              channel = "mark:removed";
              event = "mark:removed";
              payload = "AnnotationRemovedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:body-updated";
              event = "mark:body-updated";
              payload = "AnnotationBodyUpdatedPayload";
              enriched = Some ();
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:entity-tag-added";
              event = "mark:entity-tag-added";
              payload = "EntityTagChangedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:entity-tag-removed";
              event = "mark:entity-tag-removed";
              payload = "EntityTagChangedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:archived";
              event = "mark:archived";
              payload = "ResourceArchivedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:unarchived";
              event = "mark:unarchived";
              payload = "ResourceUnarchivedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:conversation-named";
              event = "mark:conversation-named";
              payload = "ConversationNamedPayload";
              enriched = None;
              stream = conversation;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:create-request";
              schema = "MarkCreateRequest";
              validate = Some "MarkCreateRequest";
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Annotation-job lifecycle flows through the \
                                 unified job:* family (job:start, \
                                 job:report-progress, job:complete, job:fail). \
                                 UI consumers filter by jobType.";
                            ];
                        };
                      String;
                      Comment { comment = [ String "Commands" ] };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:delete";
              schema = "MarkDeleteCommand";
              validate = Some "MarkDeleteCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:update-body";
              schema = "MarkUpdateBodyCommand";
              validate = Some "MarkUpdateBodyCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:archive";
              schema = "MarkArchiveCommand";
              validate = Some "MarkArchiveCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:unarchive";
              schema = "MarkUnarchiveCommand";
              validate = Some "MarkUnarchiveCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:update-entity-types";
              schema = "MarkUpdateEntityTypesCommand";
              validate = Some "MarkUpdateEntityTypesCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:create-ok";
              schema = "MarkCreateOk";
              validate = Some "MarkCreateOk";
              docs =
                {
                  lead =
                    [
                      String; Comment { comment = [ String "Command results" ] };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:create-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:commit";
              schema = "MarkCommitCommand";
              validate = Some "MarkCommitCommand";
              docs =
                {
                  lead =
                    [
                      String;
                      Doc
                        {
                          doc =
                            [
                              String
                                "Persist a detection unit's annotations as ONE \
                                 acknowledged batch. Answered only after every \
                                 annotation is in the event log, so a worker \
                                 can gate unit completion on durability \
                                 instead of on emission — which is what makes \
                                 an Archivist outage a delay rather than \
                                 silent data loss.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:commit-ok";
              schema = "MarkCommitOk";
              validate = Some "MarkCommitOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:commit-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:delete-ok";
              schema = "MarkDeleteOk";
              validate = Some "MarkDeleteOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:delete-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "mark:archive-ok";
              validate = None;
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "archive/unarchive confirmed-write replies \
                                 (bridged) — correlation-keyed acks the SDK's \
                                 Bus.request awaits. Failure routes the real \
                                 outcome back; a fire-and-forget command would \
                                 fail in silence.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:archive-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "mark:unarchive-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:unarchive-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "mark:update-entity-types-ok";
              validate = None;
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "update-entity-types confirmed-write reply \
                                 (bridged) — correlation-keyed ack the SDK's \
                                 Bus.request awaits; failure routes the real \
                                 outcome back, where a fire-and-forget command \
                                 would fail in silence.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:update-entity-types-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:name-conversation";
              schema = "MarkNameConversationCommand";
              validate = Some "MarkNameConversationCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "mark:name-conversation-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:name-conversation-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:body-update-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:requested";
              schema = "MarkRequestedEvent";
              validate = Some "MarkRequestedEvent";
              docs =
                {
                  lead =
                    [ String; Comment { comment = [ String "UI events" ] } ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:submit";
              schema = "MarkSubmitEvent";
              validate = Some "MarkSubmitEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:delegate-timeout";
              schema = "MarkDelegateTimeoutEvent";
              validate = None;
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "Client-local: a delegated job went silent \
                                 past its deadline (no progress, no \
                                 completion, no job:fail). Emitted by \
                                 mark-state-unit so the outcome-notification \
                                 layer can tell the user; a real job failure \
                                 arrives as job:fail instead and never \
                                 produces this.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [];
                  trailing =
                    "{ resourceId; motivation } — client-local UI signal";
                };
            };
          Schema
            {
              channel = "mark:create-error";
              schema = "ResourceErrorEvent";
              validate = None;
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "Client-local UI notifications for annotation \
                                 command failures, emitted by the awaiting \
                                 catch (mark-state-unit), which inherently \
                                 knows whose command failed on which resource. \
                                 Distinct from the `mark:create-failed` / \
                                 `mark:delete-failed` wire replies above: \
                                 those are Bus.request correlation plumbing \
                                 (CommandError, matched by correlationId, \
                                 delivered to the requesting client) and are \
                                 NOT for UI consumption — subscribing to them \
                                 raw toasts the requester twice.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [];
                  trailing = "{ resourceId; message } — client-local UI signal";
                };
            };
          Schema
            {
              channel = "mark:delete-error";
              schema = "ResourceErrorEvent";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs =
                {
                  lead = [];
                  trailing = "{ resourceId; message } — client-local UI signal";
                };
            };
          Schema
            {
              channel = "bind:body-error";
              schema = "ResourceErrorEvent";
              validate = None;
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "Same pattern for bind body updates initiated \
                                 by callers that cannot toast directly (e.g. \
                                 ReferenceEntry's unlink); awaiting callers \
                                 with their own toast surface (the reference \
                                 wizard) surface failures themselves instead.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [];
                  trailing = "{ resourceId; message } — client-local UI signal";
                };
            };
          Stored_event
            {
              channel = "frame:entity-type-added";
              event = "frame:entity-type-added";
              payload = "EntityTypeAddedPayload";
              enriched = None;
              stream = vocabulary;
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "FRAME FLOW — schema-layer vocabulary (entity \
                             types, tag schemas). The eighth flow.";
                        };
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Domain events (branded — system of record), \
                                 in the vocabulary's stream: no resourceId.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "frame:tag-schema-added";
              event = "frame:tag-schema-added";
              payload = "TagSchemaAddedPayload";
              enriched = None;
              stream = vocabulary;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:add-entity-type";
              schema = "FrameAddEntityTypeCommand";
              validate = Some "FrameAddEntityTypeCommand";
              docs =
                {
                  lead = [ String; Comment { comment = [ String "Commands" ] } ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:add-tag-schema";
              schema = "FrameAddTagSchemaCommand";
              validate = Some "FrameAddTagSchemaCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:entity-type-add-ok";
              schema = "FrameAddOk";
              validate = Some "FrameAddOk";
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Command results: each says whether the \
                                 vocabulary changed. A `frame:*-added` event \
                                 is recorded and published only when it did.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:entity-type-add-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:tag-schema-add-ok";
              schema = "FrameAddOk";
              validate = Some "FrameAddOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:tag-schema-add-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "principal:profiled";
              event = "principal:profiled";
              payload = "PrincipalProfiledPayload";
              enriched = None;
              stream = principal;
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "PRINCIPAL FLOW — who a principal is. One line per \
                             NAME it has had, in a stream of the principal's \
                             own. Never read by provenance: every artifact \
                             joins on the DID, and names are resolved from the \
                             projection when a record is READ.";
                        };
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Domain event (branded — system of record), in \
                                 the principal's stream: no resourceId.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "principal:profile";
              schema = "PrincipalProfileCommand";
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Command — what a principal is called: \
                                 published by the gateway, from the name the \
                                 principal's token carries, when it writes. \
                                 `_userId` is the principal's DID.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "bind:initiate";
              schema = "BindInitiateCommand";
              validate = Some "BindInitiateCommand";
              docs =
                {
                  lead =
                    [
                      String;
                      Section { section = "BIND FLOW — reference linking" };
                      String;
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "BIND FLOW" } ];
                  trailing = "";
                };
            };
          Schema
            {
              channel = "bind:update-body";
              schema = "BindUpdateBodyCommand";
              validate = Some "BindUpdateBodyCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "bind:body-updated";
              schema = "BindBodyUpdated";
              validate = Some "BindBodyUpdated";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "bind:body-update-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:search-requested";
              schema = "MatchSearchRequest";
              validate = Some "MatchSearchRequest";
              docs =
                {
                  lead =
                    [
                      String;
                      Section { section = "MATCH FLOW — search" };
                      String;
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "MATCH FLOW" } ];
                  trailing = "";
                };
            };
          Schema
            {
              channel = "match:search-results";
              schema = "MatchSearchResult";
              validate = Some "MatchSearchResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:search-failed";
              schema = "MatchSearchFailed";
              validate = Some "MatchSearchFailed";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:resources-requested";
              schema = "MatchResourcesRequest";
              validate = Some "MatchResourcesRequest";
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Searching resources by text: lexical first, \
                                 by meaning when nothing matches.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:resources-result";
              schema = "MatchResourcesResult";
              validate = Some "MatchResourcesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:resources-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:limits-requested";
              schema = "InferenceLimitsRequest";
              validate = Some "InferenceLimitsRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:limits-result";
              schema = "InferenceLimitsResult";
              validate = Some "InferenceLimitsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:limits-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:requested";
              schema = "GatherAnnotationRequest";
              validate = Some "GatherAnnotationRequest";
              docs =
                {
                  lead =
                    [
                      String;
                      Section { section = "GATHER FLOW — context gathering" };
                      String;
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "GATHER FLOW" } ];
                  trailing = "";
                };
            };
          Schema
            {
              channel = "gather:complete";
              schema = "GatherAnnotationComplete";
              validate = Some "GatherAnnotationComplete";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:failed";
              schema = "GatherFailed";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "GatherFailed" };
            };
          Schema
            {
              channel = "gather:resource-requested";
              schema = "GatherResourceRequest";
              validate = Some "GatherResourceRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:resource-complete";
              schema = "GatherResourceComplete";
              validate = Some "GatherResourceComplete";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:resource-failed";
              schema = "GatherResourceFailed";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "GatherResourceFailed" };
            };
          Schema
            {
              channel = "gather:summary-requested";
              schema = "GatherSummaryRequest";
              validate = Some "GatherSummaryRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Envelope
            {
              channel = "gather:summary-result";
              schema = "ContextualSummaryResponse";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs =
                {
                  lead = [];
                  trailing = "{ response: ContextualSummaryResponse }";
                };
            };
          Schema
            {
              channel = "gather:summary-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "gather:referenced-by-requested";
              schema = "GatherReferencedByRequest";
              validate = Some "GatherReferencedByRequest";
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "What refers to a resource: the annotations \
                                 elsewhere that cite it.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:referenced-by-result";
              schema = "GatherReferencedByResult";
              validate = Some "GatherReferencedByResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:referenced-by-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:limits-requested";
              schema = "InferenceLimitsRequest";
              validate = Some "InferenceLimitsRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:limits-result";
              schema = "InferenceLimitsResult";
              validate = Some "InferenceLimitsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:limits-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resource-requested";
              schema = "BrowseResourceRequest";
              validate = Some "BrowseResourceRequest";
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "BROWSE FLOW — knowledge base reads + UI navigation";
                        };
                      String;
                      Comment { comment = [ String "Reads." ] };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "BROWSE FLOW" } ];
                  trailing = "";
                };
            };
          Schema
            {
              channel = "browse:resource-result";
              schema = "BrowseResourceResult";
              validate = Some "BrowseResourceResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resource-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "browse:resources-requested";
              schema = "BrowseResourcesRequest";
              validate = Some "BrowseResourcesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resources-result";
              schema = "BrowseResourcesResult";
              validate = Some "BrowseResourcesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resources-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-requested";
              schema = "BrowseAnnotationRequest";
              validate = Some "BrowseAnnotationRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-result";
              schema = "BrowseAnnotationResult";
              validate = Some "BrowseAnnotationResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:events-requested";
              schema = "BrowseEventsRequest";
              validate = Some "BrowseEventsRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:events-result";
              schema = "BrowseEventsResult";
              validate = Some "BrowseEventsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:events-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-history-requested";
              schema = "BrowseAnnotationHistoryRequest";
              validate = Some "BrowseAnnotationHistoryRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-history-result";
              schema = "BrowseAnnotationHistoryResult";
              validate = Some "BrowseAnnotationHistoryResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-history-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-types-requested";
              schema = "BrowseEntityTypesRequest";
              validate = Some "BrowseEntityTypesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-types-result";
              schema = "BrowseEntityTypesResult";
              validate = Some "BrowseEntityTypesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-types-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:tag-schemas-requested";
              schema = "BrowseTagSchemasRequest";
              validate = Some "BrowseTagSchemasRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:tag-schemas-result";
              schema = "BrowseTagSchemasResult";
              validate = Some "BrowseTagSchemasResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:tag-schemas-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:engines-requested";
              schema = "BrowseEnginesRequest";
              validate = Some "BrowseEnginesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:engines-result";
              schema = "BrowseEnginesResult";
              validate = Some "BrowseEnginesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:engines-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:profiles-requested";
              schema = "BrowseProfilesRequest";
              validate = Some "BrowseProfilesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:profiles-result";
              schema = "BrowseProfilesResult";
              validate = Some "BrowseProfilesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:profiles-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:kb-requested";
              schema = "BrowseKbRequest";
              validate = Some "BrowseKbRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:kb-result";
              schema = "BrowseKbResult";
              validate = Some "BrowseKbResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:kb-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:directory-requested";
              schema = "BrowseDirectoryRequest";
              validate = Some "BrowseDirectoryRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:directory-result";
              schema = "BrowseDirectoryResult";
              validate = Some "BrowseDirectoryResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:directory-failed";
              schema = "BrowseDirectoryFailed";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "BrowseDirectoryFailed" };
            };
          Schema
            {
              channel = "browse:conversations-requested";
              schema = "BrowseConversationsRequest";
              validate = Some "BrowseConversationsRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:conversations-result";
              schema = "BrowseConversationsResult";
              validate = Some "BrowseConversationsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:conversations-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:click";
              schema = "BrowseClickEvent";
              validate = Some "BrowseClickEvent";
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "UI events (session-scoped — fire on the \
                                 client bus, tied to a KB)";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resource-open";
              schema = "BrowseResourceOpenEvent";
              validate = Some "BrowseResourceOpenEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resource-viewed";
              schema = "BrowseResourceViewedEvent";
              validate = Some "BrowseResourceViewedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-type-clicked";
              schema = "BrowseEntityTypeClickedEvent";
              validate = Some "BrowseEntityTypeClickedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "panel:toggle";
              schema = "BrowsePanelToggleEvent";
              validate = Some "BrowsePanelToggleEvent";
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "SHELL — app-scoped UI events (fire on \
                             XynologBrowser's bus, not the per-session client \
                             bus). These must work regardless of whether a KB \
                             session is active: panel toggles, sidebar, tab \
                             bar, routing.";
                        };
                      String;
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "SHELL (app-scoped UI events, fire on \
                             XynologBrowser bus)";
                        };
                    ];
                  trailing = "";
                };
            };
          Schema
            {
              channel = "panel:open";
              schema = "BrowsePanelOpenEvent";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Void
            {
              channel = "panel:close";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Void
            {
              channel = "shell:sidebar-toggle";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Schema
            {
              channel = "tabs:close";
              schema = "BrowseResourceCloseEvent";
              validate = Some "BrowseResourceCloseEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "tabs:reorder";
              schema = "BrowseResourceReorderEvent";
              validate = Some "BrowseResourceReorderEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "nav:link-clicked";
              schema = "BrowseLinkClickedEvent";
              validate = Some "BrowseLinkClickedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "nav:push";
              schema = "BrowseRouterPushEvent";
              validate = Some "BrowseRouterPushEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "nav:external";
              schema = "BrowseExternalNavigateEvent";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs =
                {
                  lead = [];
                  trailing = "includes runtime `cancelFallback: () => void`";
                };
            };
          Schema
            {
              channel = "beckon:hover";
              schema = "BeckonHoverEvent";
              validate = Some "BeckonHoverEvent";
              docs =
                {
                  lead =
                    [
                      String;
                      Section { section = "BECKON FLOW — annotation attention" };
                      String;
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "BECKON FLOW" } ];
                  trailing = "";
                };
            };
          Schema
            {
              channel = "beckon:focus";
              schema = "BeckonFocusEvent";
              validate = Some "BeckonFocusEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "beckon:sparkle";
              schema = "BeckonSparkleEvent";
              validate = Some "BeckonSparkleEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:started";
              event = "job:started";
              payload = "JobStartedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section = "JOB FLOW — worker commands + domain events";
                        };
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Domain events (branded — system of record)";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "JOB FLOW" } ];
                  trailing = "StoredEvent";
                };
            };
          Stored_event
            {
              channel = "job:assigned";
              event = "job:assigned";
              payload = "JobAssignedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:cancel-accepted";
              event = "job:cancel-accepted";
              payload = "JobCancelAcceptedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:released";
              event = "job:released";
              payload = "JobReleasedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:completed";
              event = "job:completed";
              payload = "JobCompletedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:failed";
              event = "job:failed";
              payload = "JobFailedPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:cancelled";
              event = "job:cancelled";
              payload = "JobCancelledPayload";
              enriched = None;
              stream = resource;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:start";
              schema = "JobStartCommand";
              validate = Some "JobStartCommand";
              docs =
                {
                  lead = [ String; Comment { comment = [ String "Commands" ] } ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:assign";
              schema = "JobAssignCommand";
              validate = Some "JobAssignCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:append";
              schema = "JobAppendCommand";
              validate = Some "JobAppendCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:append-ok";
              schema = "JobAppendOk";
              validate = Some "JobAppendOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:append-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:report-progress";
              schema = "JobReportProgressCommand";
              validate = Some "JobReportProgressCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:complete";
              schema = "JobCompleteCommand";
              validate = Some "JobCompleteCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:fail";
              schema = "JobFailCommand";
              validate = Some "JobFailCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:checkpoint";
              schema = "JobCheckpointCommand";
              validate = Some "JobCheckpointCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:queued";
              schema = "JobQueuedEvent";
              validate = Some "JobQueuedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:cancel-requested";
              schema = "JobCancelRequest";
              validate = Some "JobCancelRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:cancel";
              schema = "JobCancelCommand";
              validate = Some "JobCancelCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:conclude";
              schema = "JobConclusion";
              validate = Some "JobConclusion";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:announce";
              schema = "JobAnnouncement";
              validate = Some "JobAnnouncement";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:limits-requested";
              schema = "InferenceLimitsRequest";
              validate = Some "InferenceLimitsRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:limits-result";
              schema = "InferenceLimitsResult";
              validate = Some "InferenceLimitsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:limits-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:status-requested";
              schema = "JobStatusRequest";
              validate = Some "JobStatusRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:list-requested";
              schema = "JobListRequest";
              validate = Some "JobListRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:create";
              schema = "JobCreateCommand";
              validate = Some "JobCreateCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:ask";
              schema = "JobAskCommand";
              validate = Some "JobAskCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:claim";
              schema = "JobClaimCommand";
              validate = Some "JobClaimCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:status-result";
              schema = "JobStatusResult";
              validate = Some "JobStatusResult";
              docs =
                {
                  lead = [ String; Comment { comment = [ String "Results" ] } ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:status-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "job:list-result";
              schema = "JobListResult";
              validate = Some "JobListResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:list-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:created";
              schema = "JobCreatedResult";
              validate = Some "JobCreatedResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:create-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:ask-ok";
              schema = "JobCreatedResult";
              validate = Some "JobCreatedResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:ask-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:claimed";
              schema = "JobClaimedResult";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:claim-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Envelope
            {
              channel = "job:cancel-ok";
              schema = "JobCancelResult";
              validate = None;
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "confirmed-write reply to a cancellation: \
                                 whether the queue acted on the job it named \
                                 (a pending job is cancelled; a running one is \
                                 left to its worker). Failure surfaces a queue \
                                 error rather than being swallowed.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:cancel-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "conversation:run-started";
              event = "conversation:run-started";
              payload = "RunStartedPayload";
              enriched = None;
              stream = conversation;
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "CONVERSATIONS — running a model over one: what it \
                             was given, the tools it called, and how the run \
                             ended";
                        };
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Domain events (branded — system of record)";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "CONVERSATIONS" } ];
                  trailing = "";
                };
            };
          Stored_event
            {
              channel = "conversation:tools-called";
              event = "conversation:tools-called";
              payload = "ToolsCalledPayload";
              enriched = None;
              stream = conversation;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "conversation:tool-returned";
              event = "conversation:tool-returned";
              payload = "ToolReturnedPayload";
              enriched = None;
              stream = conversation;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "conversation:run-ended";
              event = "conversation:run-ended";
              payload = "RunEndedPayload";
              enriched = None;
              stream = conversation;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:start-run";
              schema = "ConversationStartRunCommand";
              validate = Some "ConversationStartRunCommand";
              docs =
                {
                  lead =
                    [
                      Comment
                        {
                          comment =
                            [
                              String
                                "Commands, each answered once what it says is \
                                 recorded";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "conversation:start-run-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:start-run-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:call-tools";
              schema = "ConversationCallToolsCommand";
              validate = Some "ConversationCallToolsCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "conversation:call-tools-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:call-tools-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:return-tool";
              schema = "ConversationReturnToolCommand";
              validate = Some "ConversationReturnToolCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "conversation:return-tool-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:return-tool-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:end-run";
              schema = "ConversationEndRunCommand";
              validate = Some "ConversationEndRunCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "conversation:end-run-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "conversation:end-run-failed";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "weave:applied";
              schema = "WeaveApplied";
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Section
                        {
                          section =
                            "WEAVE FLOW — graph projection progress, pushed by \
                             the Weaver, not polled";
                        };
                      String;
                      Doc
                        {
                          doc =
                            [
                              String
                                "Emitted by the Weaver after applying an event \
                                 (or a batch's last event) for a resource to \
                                 the graph. `sequenceNumber` is the \
                                 resource-stream sequence of the last applied \
                                 event. Folded by the Librarian's \
                                 `WeaveProgress` into a process-local applied \
                                 map that its `when_applied` barrier awaits. \
                                 The Weaver runs as its own process, so the \
                                 signal reaches the fold over the bus.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "WEAVE FLOW" } ];
                  trailing = "{ resourceId; sequenceNumber }";
                };
            };
          Schema
            {
              channel = "smelt:settled";
              schema = "SmeltSettled";
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Signal — the vector projection's per-resource \
                                 decision report: emitted by the Smelter after \
                                 indexing a resource's content ('indexed') or \
                                 after deciding not to ('skipped', with a \
                                 `reason` naming the decline: 'no-extractor', \
                                 'empty', or one of the PDF decline classes). \
                                 Keyed by the checksum of the bytes inspected \
                                 — \"settled at C\" is read-your-writes for \
                                 exactly that content. NEVER emitted on \
                                 transient failures: an error is not a \
                                 decision. Nor of a resource whose text is \
                                 derived, until it has an anchored text of its \
                                 present bytes. Consumed by whoever waits for \
                                 the content to be indexed, as the Librarian \
                                 does. This is the Smelter's single outbound \
                                 signal.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [];
                  trailing = "{ resourceId; contentChecksum; outcome; reason? }";
                };
            };
          Schema
            {
              channel = "weave:rebuild";
              schema = "WeaveRebuildCommand";
              validate = Some "WeaveRebuildCommand";
              docs =
                {
                  lead =
                    [
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Command — rebuild the graph projection from \
                                 the event log (full when resourceId is \
                                 absent, one resource when present). Served by \
                                 the Weaver over the bus: a direct \
                                 `rebuildAll()`/`rebuildResource()` call \
                                 cannot reach a Weaver running in its own \
                                 container. Correlated request/reply via the \
                                 BUS_OPERATIONS registry.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "weave:rebuild-ok";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "no fields" };
            };
          Schema
            {
              channel = "weave:rebuild-failed";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "settings:theme-changed";
              schema = "SettingsThemeChangedEvent";
              validate = Some "SettingsThemeChangedEvent";
              docs =
                {
                  lead =
                    [
                      String;
                      Section { section = "SETTINGS (Browser-only)" };
                      String;
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead =
                    [ String; Section { section = "SETTINGS (Browser-only)" } ];
                  trailing = "";
                };
            };
          Void
            {
              channel = "settings:line-numbers-toggled";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Schema
            {
              channel = "settings:locale-changed";
              schema = "SettingsLocaleChangedEvent";
              validate = Some "SettingsLocaleChangedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "settings:hover-delay-changed";
              schema = "SettingsHoverDelayChangedEvent";
              validate = Some "SettingsHoverDelayChangedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "bus:resume-gap";
              schema = "BusResumeGap";
              validate = None;
              docs =
                {
                  lead =
                    [
                      String;
                      Section { section = "SSE infrastructure" };
                      String;
                      Doc
                        {
                          doc =
                            [
                              String
                                "Written by the `/bus/subscribe` handler when \
                                 a scoped entry's `lastEventId` cannot be \
                                 honoured — the watermark is unparseable or \
                                 names another scope, the record no longer \
                                 holds the events after it, or the record \
                                 could not be read. The client falls back to \
                                 invalidating what it caches for that scope \
                                 and re-reading it.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs =
                {
                  lead = [ String; Section { section = "SSE infrastructure" } ];
                  trailing = "";
                };
            };
          Schema
            {
              channel = "session:joined";
              schema = "SessionJoinedEvent";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "session:left";
              schema = "SessionLeftEvent";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
        ];
      operations =
        [
          {
            request = "bind:update-body";
            result = "bind:body-updated";
            failure = "bind:body-update-failed";
            answered_by = Archivist;
            docs = { lead = [ Section { section = "BIND" } ]; trailing = "" };
          };
          {
            request = "browse:resource-requested";
            result = "browse:resource-result";
            failure = "browse:resource-failed";
            answered_by = Archivist;
            docs =
              {
                lead = [ String; Section { section = "BROWSE (reads)" } ];
                trailing = "";
              };
          };
          {
            request = "browse:resources-requested";
            result = "browse:resources-result";
            failure = "browse:resources-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:annotation-requested";
            result = "browse:annotation-result";
            failure = "browse:annotation-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:annotation-history-requested";
            result = "browse:annotation-history-result";
            failure = "browse:annotation-history-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:events-requested";
            result = "browse:events-result";
            failure = "browse:events-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:entity-types-requested";
            result = "browse:entity-types-result";
            failure = "browse:entity-types-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:tag-schemas-requested";
            result = "browse:tag-schemas-result";
            failure = "browse:tag-schemas-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:engines-requested";
            result = "browse:engines-result";
            failure = "browse:engines-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:profiles-requested";
            result = "browse:profiles-result";
            failure = "browse:profiles-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:kb-requested";
            result = "browse:kb-result";
            failure = "browse:kb-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:directory-requested";
            result = "browse:directory-result";
            failure = "browse:directory-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "browse:conversations-requested";
            result = "browse:conversations-result";
            failure = "browse:conversations-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "frame:add-entity-type";
            result = "frame:entity-type-add-ok";
            failure = "frame:entity-type-add-failed";
            answered_by = Archivist;
            docs =
              {
                lead =
                  [ String; Section { section = "FRAME (KB schema writes)" } ];
                trailing = "";
              };
          };
          {
            request = "frame:add-tag-schema";
            result = "frame:tag-schema-add-ok";
            failure = "frame:tag-schema-add-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "gather:requested";
            result = "gather:complete";
            failure = "gather:failed";
            answered_by = Librarian;
            docs =
              {
                lead = [ String; Section { section = "GATHER" } ];
                trailing = "";
              };
          };
          {
            request = "gather:resource-requested";
            result = "gather:resource-complete";
            failure = "gather:resource-failed";
            answered_by = Librarian;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "gather:summary-requested";
            result = "gather:summary-result";
            failure = "gather:summary-failed";
            answered_by = Librarian;
            docs =
              {
                lead =
                  [
                    Comment
                      {
                        comment =
                          [
                            String
                              "dormant — handler registered, no client caller \
                               (annotation summary)";
                          ];
                      };
                  ];
                trailing = "";
              };
          };
          {
            request = "gather:referenced-by-requested";
            result = "gather:referenced-by-result";
            failure = "gather:referenced-by-failed";
            answered_by = Librarian;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "gather:limits-requested";
            result = "gather:limits-result";
            failure = "gather:limits-failed";
            answered_by = Librarian;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "job:create";
            result = "job:created";
            failure = "job:create-failed";
            answered_by = Dispatcher;
            docs =
              { lead = [ String; Section { section = "JOB" } ]; trailing = "" };
          };
          {
            request = "job:ask";
            result = "job:ask-ok";
            failure = "job:ask-failed";
            answered_by = Dispatcher;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "job:status-requested";
            result = "job:status-result";
            failure = "job:status-failed";
            answered_by = Dispatcher;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "job:list-requested";
            result = "job:list-result";
            failure = "job:list-failed";
            answered_by = Dispatcher;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "job:limits-requested";
            result = "job:limits-result";
            failure = "job:limits-failed";
            answered_by = Worker;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "job:cancel-requested";
            result = "job:cancel-ok";
            failure = "job:cancel-failed";
            answered_by = Dispatcher;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "job:claim";
            result = "job:claimed";
            failure = "job:claim-failed";
            answered_by = Dispatcher;
            docs =
              {
                lead =
                  [
                    Comment
                      {
                        comment =
                          [
                            String
                              "worker-side: the worker claims a queued job \
                               (not an SDK call)";
                          ];
                      };
                  ];
                trailing = "";
              };
          };
          {
            request = "job:append";
            result = "job:append-ok";
            failure = "job:append-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "conversation:start-run";
            result = "conversation:start-run-ok";
            failure = "conversation:start-run-failed";
            answered_by = Archivist;
            docs =
              {
                lead = [ String; Section { section = "CONVERSATIONS" } ];
                trailing = "";
              };
          };
          {
            request = "conversation:call-tools";
            result = "conversation:call-tools-ok";
            failure = "conversation:call-tools-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "conversation:return-tool";
            result = "conversation:return-tool-ok";
            failure = "conversation:return-tool-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "conversation:end-run";
            result = "conversation:end-run-ok";
            failure = "conversation:end-run-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "mark:create-request";
            result = "mark:create-ok";
            failure = "mark:create-failed";
            answered_by = Archivist;
            docs =
              { lead = [ String; Section { section = "MARK" } ]; trailing = "" };
          };
          {
            request = "mark:commit";
            result = "mark:commit-ok";
            failure = "mark:commit-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "mark:delete";
            result = "mark:delete-ok";
            failure = "mark:delete-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "mark:archive";
            result = "mark:archive-ok";
            failure = "mark:archive-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "mark:unarchive";
            result = "mark:unarchive-ok";
            failure = "mark:unarchive-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "mark:update-entity-types";
            result = "mark:update-entity-types-ok";
            failure = "mark:update-entity-types-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "mark:name-conversation";
            result = "mark:name-conversation-ok";
            failure = "mark:name-conversation-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "match:search-requested";
            result = "match:search-results";
            failure = "match:search-failed";
            answered_by = Librarian;
            docs =
              {
                lead =
                  [
                    String;
                    Section { section = "MATCH" };
                    Comment
                      {
                        comment =
                          [
                            String "take-1 dressed as an Observable in the SDK";
                          ];
                      };
                  ];
                trailing = "";
              };
          };
          {
            request = "match:resources-requested";
            result = "match:resources-result";
            failure = "match:resources-failed";
            answered_by = Librarian;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "match:limits-requested";
            result = "match:limits-result";
            failure = "match:limits-failed";
            answered_by = Librarian;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "weave:rebuild";
            result = "weave:rebuild-ok";
            failure = "weave:rebuild-failed";
            answered_by = Weaver;
            docs =
              {
                lead =
                  [
                    String;
                    Section { section = "WEAVE" };
                    Comment
                      {
                        comment =
                          [
                            String
                              "Graph-projection rebuild, served by the Weaver";
                          ];
                      };
                  ];
                trailing = "";
              };
          };
          {
            request = "yield:create";
            result = "yield:create-ok";
            failure = "yield:create-failed";
            answered_by = Archivist;
            docs =
              {
                lead =
                  [
                    String;
                    Section { section = "YIELD" };
                    Comment
                      {
                        comment =
                          [
                            String
                              "clients refresh on the persisted \
                               `yield:created`, never on the -ok reply";
                          ];
                      };
                  ];
                trailing = "";
              };
          };
          {
            request = "yield:clone-persist";
            result = "yield:clone-persist-ok";
            failure = "yield:clone-persist-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "yield:update";
            result = "yield:update-ok";
            failure = "yield:update-failed";
            answered_by = Archivist;
            docs =
              {
                lead =
                  [
                    Comment
                      {
                        comment =
                          [
                            String
                              "dormant — handler in stower exists, no request \
                               emitter";
                          ];
                      };
                  ];
                trailing = "";
              };
          };
          {
            request = "yield:clone-create";
            result = "yield:clone-created";
            failure = "yield:clone-create-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "yield:clone-resource-requested";
            result = "yield:clone-resource-result";
            failure = "yield:clone-resource-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "yield:clone-token-requested";
            result = "yield:clone-token-generated";
            failure = "yield:clone-token-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
          {
            request = "yield:add-turn";
            result = "yield:add-turn-ok";
            failure = "yield:add-turn-failed";
            answered_by = Archivist;
            docs = { lead = []; trailing = "" };
          };
        ];
      docs =
        {
          event_name =
            [
              String
                "Any valid channel name on the EventBus — `keyof EventMap`, \
                 the root channel type. Two subsets matter, and confusing them \
                 is a silent-failure trap:";
              Object
                {
                  items =
                    [
                      "`EmittableChannel` (below) — channels with a non-null \
                       `CHANNEL_SCHEMAS` entry; what you EMIT (the `/bus/emit` \
                       gateway validates the payload).";
                      "`BridgedChannel` (`bridged-channels.ts`) — the \
                       transport fan-in set; the only channels a client can \
                       SUBSCRIBE to over a concrete transport.";
                    ];
                };
              String
                "Request/reply (`Bus.request`) emits on an `EmittableChannel` \
                 and subscribes on `BridgedChannel` replies. A reply channel \
                 that is a valid `EventName` but NOT in `BRIDGED_CHANNELS` is \
                 never delivered → the request times out with no compile or \
                 runtime error. `Bus.request` therefore takes no reply \
                 channels: it looks them up in `BUS_OPERATIONS`, from which \
                 `BRIDGED_CHANNELS` derives.";
            ];
          enriched_events =
            [
              String
                "Channels whose published event carries the annotation as it \
                 stands in the view — the registry's `enriched` flag, \
                 generated so the flag and the code that acts on it cannot \
                 disagree.";
              String
                "The enricher switches on THIS list: a flag with no case fails \
                 to compile rather than silently never attaching, which \
                 consumers cannot detect because `annotation` is optional and \
                 their absent-branch is indistinguishable from a genuine \
                 decline.";
              String
                "Typed `PersistedEventType`, not `EventName`: the validator \
                 already allows the flag only on a stored event, so this makes \
                 enriched ⊆ persisted a compile-time fact rather than a \
                 convention.";
            ];
          channel_schemas =
            [
              String "The map from each bus channel to its OpenAPI schema name.";
              String
                "Every `EventName` must appear. The `satisfies` clause below \
                 enforces completeness at compile time — adding a channel to \
                 `EventMap` without adding an entry here is a build error.";
              String "Values:";
              Object
                {
                  items =
                    [
                      "`<SchemaName>`: payload validates against \
                       `components['schemas'][SchemaName]`.";
                      "`null`: no single-schema validation. Used for branded \
                       `StoredEvent` wrappers, `void` UI signals, inline \
                       wrapper types (e.g. `{ response: T }`), and the \
                       channels `mayEmit.nobody` lists. These are not \
                       validated by `/bus/emit`.";
                    ];
                };
              String
                "The gateway's `/bus/emit` route validates against the same \
                 registry entries. Consumers can use this map for client-side \
                 pre-flight validation before emitting.";
            ];
          emittable_channel =
            [
              String
                "Channels where `/bus/emit` validates the payload (non-null \
                 schema).";
            ];
        };
      in_process =
        {
          doc =
            [
              String
                "Explicitly LOCAL-ONLY: these channels never cross the signal \
                 plane — UI signals, event-log appends, and single-process \
                 relays. Membership is a DECISION, not a default: a channel \
                 absent from every class (operations, outboundCommands, \
                 bridgedBroadcasts, here) refuses to generate. There is no \
                 fallthrough: one would silently classify a wire channel such \
                 as `job:queued` as in-process and starve every worker.";
            ];
          channels =
            [
              "yield:clone";
              "mark:requested";
              "mark:submit";
              "mark:delegate-timeout";
              "mark:create-error";
              "mark:delete-error";
              "bind:body-error";
              "bind:initiate";
              "browse:entity-type-clicked";
              "panel:toggle";
              "panel:open";
              "panel:close";
              "shell:sidebar-toggle";
              "tabs:close";
              "tabs:reorder";
              "nav:link-clicked";
              "nav:push";
              "nav:external";
              "beckon:hover";
              "settings:theme-changed";
              "settings:line-numbers-toggled";
              "settings:locale-changed";
              "settings:hover-delay-changed";
            ];
        };
      kind =
        {
          doc =
            [
              String
                "How a wire-crossing channel behaves. An OPERATION's channels \
                 are absent: their kind follows from `operations`, and \
                 restating a derivable fact is a mirror with nothing to gate \
                 it.";
              String
                "`kind`, not `shape` — `channels[]` entries already use \
                 `shape` for the PAYLOAD shape, and two facts under one key in \
                 one file is the disease this taxonomy exists to cure.";
              Object
                {
                  items =
                    [
                      "command — no reply pair; a directive for whichever \
                       single handler owns it";
                      "event — a fact announced after it happened; consumers \
                       react, nobody replies";
                    ];
                };
            ];
          command =
            [
              "job:checkpoint";
              "job:cancel";
              "job:start";
              "job:assign";
              "mark:update-body";
              "principal:profile";
            ];
          event =
            [
              "job:report-progress";
              "job:complete";
              "job:fail";
              "job:queued";
              "job:conclude";
              "job:announce";
              "smelt:settled";
              "frame:entity-type-added";
              "frame:tag-schema-added";
              "yield:created";
              "yield:updated";
              "yield:cloned";
              "yield:moved";
              "beckon:focus";
              "beckon:sparkle";
              "bus:resume-gap";
              "browse:resource-open";
              "browse:resource-viewed";
              "session:joined";
              "session:left";
              "browse:click";
              "mark:body-updated";
              "weave:applied";
              "yield:representation-added";
              "yield:representation-removed";
              "mark:added";
              "mark:removed";
              "mark:entity-tag-added";
              "mark:entity-tag-removed";
              "mark:archived";
              "mark:unarchived";
              "job:started";
              "job:assigned";
              "job:cancel-accepted";
              "job:released";
              "job:completed";
              "job:failed";
              "job:cancelled";
              "mark:body-update-failed";
              "principal:profiled";
              "yield:turn-added";
              "mark:conversation-named";
              "conversation:run-started";
              "conversation:tools-called";
              "conversation:tool-returned";
              "conversation:run-ended";
            ];
        };
      audience =
        {
          doc =
            [
              String
                "WHO receives a wire-crossing channel — independent of `kind` \
                 and of `recorded`. An OPERATION's channels are absent: a \
                 request reaches the one service that answers it, and a reply \
                 is correlated-addressed to its owner.";
              Object
                {
                  items =
                    [
                      "everyone — every full client subscribes, with every \
                       operation's reply channels (derives BRIDGED_CHANNELS)";
                      "scoped — delivered to clients that joined the frame's \
                       RESOURCE scope (derives RESOURCE_SCOPED_CHANNELS)";
                      "declared — only clients whose manifest names it: \
                       workers, sidecars, and the gateway's own handlers";
                    ];
                };
            ];
          everyone =
            [
              "job:report-progress";
              "job:complete";
              "job:fail";
              "job:conclude";
              "job:announce";
              "smelt:settled";
              "frame:entity-type-added";
              "frame:tag-schema-added";
              "yield:created";
              "yield:updated";
              "yield:cloned";
              "yield:moved";
              "beckon:focus";
              "beckon:sparkle";
              "bus:resume-gap";
              "browse:resource-open";
              "browse:resource-viewed";
              "session:joined";
              "session:left";
              "browse:click";
              "yield:turn-added";
              "mark:conversation-named";
              "conversation:run-started";
              "conversation:run-ended";
            ];
          scoped =
            [
              "mark:body-updated";
              "yield:representation-added";
              "yield:representation-removed";
              "mark:added";
              "mark:removed";
              "mark:entity-tag-added";
              "mark:entity-tag-removed";
              "mark:archived";
              "mark:unarchived";
              "job:started";
              "job:assigned";
              "job:cancel-accepted";
              "job:released";
              "job:completed";
              "job:failed";
              "job:cancelled";
            ];
          declared =
            [
              "job:queued";
              "job:checkpoint";
              "job:cancel";
              "job:start";
              "job:assign";
              "mark:update-body";
              "weave:applied";
              "mark:body-update-failed";
              "principal:profiled";
              "principal:profile";
              "conversation:tools-called";
              "conversation:tool-returned";
            ];
        };
      effect_ =
        {
          doc =
            [
              String
                "Does emitting this channel CHANGE the knowledge base, or only \
                 ask it something?";
              String
                "A WRITE is an act: it appends to the event log, or it \
                 enqueues or transitions durable work the log will later cite. \
                 A READ answers from state that already exists and leaves \
                 nothing behind — every `browse:*` request, and the three \
                 lookups that merely resolve a token or a summary.";
              String
                "The domain is an operation's request or a `kind: command`: \
                 the channels that ask the knowledge base to act. Replies and \
                 events are absent because they report what has already \
                 happened, and in-process signals because they never reach the \
                 gateway, so the question does not arise. Every channel of the \
                 domain names one side or the other, and the compiler refuses \
                 one that names neither — there is no default.";
              String
                "The gateway reads this to decide when the record learns a \
                 principal's name: a `_userId` stamp is NOT the test, because \
                 a read carries one too. Someone who signs in and only browses \
                 is never named, and the profile publish rate is the WRITE \
                 rate rather than the emit rate — orders of magnitude apart.";
            ];
          writes =
            [
              "bind:update-body";
              "conversation:call-tools";
              "conversation:end-run";
              "conversation:return-tool";
              "conversation:start-run";
              "frame:add-entity-type";
              "frame:add-tag-schema";
              "job:append";
              "job:ask";
              "job:assign";
              "job:cancel";
              "job:cancel-requested";
              "job:checkpoint";
              "job:claim";
              "job:create";
              "job:start";
              "mark:archive";
              "mark:commit";
              "mark:create-request";
              "mark:delete";
              "mark:name-conversation";
              "mark:unarchive";
              "mark:update-body";
              "mark:update-entity-types";
              "principal:profile";
              "weave:rebuild";
              "yield:add-turn";
              "yield:clone-create";
              "yield:clone-persist";
              "yield:create";
              "yield:update";
            ];
          reads =
            [
              "browse:engines-requested";
              "browse:annotation-history-requested";
              "browse:annotation-requested";
              "browse:directory-requested";
              "browse:conversations-requested";
              "browse:entity-types-requested";
              "browse:events-requested";
              "browse:kb-requested";
              "browse:profiles-requested";
              "browse:resource-requested";
              "browse:resources-requested";
              "browse:tag-schemas-requested";
              "gather:limits-requested";
              "gather:referenced-by-requested";
              "gather:requested";
              "gather:resource-requested";
              "gather:summary-requested";
              "job:limits-requested";
              "job:status-requested";
              "job:list-requested";
              "match:limits-requested";
              "match:resources-requested";
              "match:search-requested";
              "yield:clone-resource-requested";
              "yield:clone-token-requested";
            ];
        };
      may_emit =
        {
          doc =
            [
              String
                "Who may emit a channel through the gateway's `/bus/emit`: any \
                 principal, a principal whose token carries one role, or \
                 nobody. The gateway refuses an emit from anyone else, before \
                 it reads the payload.";
              String
                "What a channel requires follows from what it is, so it is the \
                 same in every deployment: an event of the record says the \
                 record changed, and only what keeps the record may announce \
                 it. Who holds a role is each deployment's, granted at its \
                 issuer (definitions/tables/principals/roles.ml); whether one \
                 request is granted is the answering service's.";
              String
                "Two classes are derived, not listed: an operation's result \
                 and failure need the role `replies` names, since a service \
                 answers a request, and an inProcess channel is emitted by \
                 nobody, since it never crosses. The one exception is an \
                 operation a worker answers, `job:limits-requested`: a worker \
                 holds no service's role, so `xynolog-worker` lists both its \
                 replies. Every other channel names exactly one member, and \
                 the compiler refuses one that names none — there is no \
                 default.";
            ];
          anyone =
            [
              "yield:create";
              "yield:clone-persist";
              "yield:update";
              "yield:clone-token-requested";
              "yield:clone-resource-requested";
              "yield:clone-create";
              "yield:add-turn";
              "mark:create-request";
              "mark:delete";
              "mark:archive";
              "mark:unarchive";
              "mark:update-entity-types";
              "mark:commit";
              "mark:name-conversation";
              "frame:add-entity-type";
              "frame:add-tag-schema";
              "bind:update-body";
              "match:search-requested";
              "match:resources-requested";
              "match:limits-requested";
              "gather:requested";
              "gather:resource-requested";
              "gather:summary-requested";
              "gather:referenced-by-requested";
              "gather:limits-requested";
              "browse:resource-requested";
              "browse:resources-requested";
              "browse:annotation-requested";
              "browse:events-requested";
              "browse:annotation-history-requested";
              "browse:entity-types-requested";
              "browse:tag-schemas-requested";
              "browse:engines-requested";
              "browse:profiles-requested";
              "browse:kb-requested";
              "browse:directory-requested";
              "browse:conversations-requested";
              "browse:click";
              "browse:resource-open";
              "browse:resource-viewed";
              "beckon:focus";
              "beckon:sparkle";
              "job:cancel-requested";
              "job:limits-requested";
              "job:status-requested";
              "job:list-requested";
              "job:create";
              "job:claim";
              "conversation:start-run";
              "conversation:call-tools";
              "conversation:return-tool";
              "conversation:end-run";
              "weave:rebuild";
            ];
          roles =
            [
              {
                role = "xynolog-worker";
                channels =
                  [
                    "job:start";
                    "job:report-progress";
                    "job:complete";
                    "job:fail";
                    "job:checkpoint";
                    "job:cancel";
                    "job:limits-result";
                    "job:limits-failed";
                  ];
              };
              {
                role = "xynolog-service";
                channels =
                  [
                    "yield:created";
                    "yield:cloned";
                    "yield:updated";
                    "yield:moved";
                    "yield:representation-added";
                    "yield:representation-removed";
                    "mark:added";
                    "mark:removed";
                    "mark:body-updated";
                    "mark:entity-tag-added";
                    "mark:entity-tag-removed";
                    "mark:archived";
                    "mark:unarchived";
                    "mark:update-body";
                    "mark:body-update-failed";
                    "frame:entity-type-added";
                    "frame:tag-schema-added";
                    "principal:profiled";
                    "job:started";
                    "job:assigned";
                    "job:cancel-accepted";
                    "job:released";
                    "job:completed";
                    "job:failed";
                    "job:cancelled";
                    "yield:turn-added";
                    "mark:conversation-named";
                    "conversation:run-started";
                    "conversation:tools-called";
                    "conversation:tool-returned";
                    "conversation:run-ended";
                    "job:append";
                    "job:ask";
                    "job:assign";
                    "job:queued";
                    "job:conclude";
                    "job:announce";
                    "weave:applied";
                    "smelt:settled";
                  ];
              };
            ];
          nobody =
            [
              "bus:resume-gap";
              "session:joined";
              "session:left";
              "principal:profile";
            ];
          replies = "xynolog-service";
        };
      instrument =
        {
          doc =
            [
              String
                "May the emitter of this channel say what they did it with? \
                 `field` is the member of the payload that says it: a list of \
                 Instrument, a model or an application or a pen, each by its \
                 name. It is the emitter's own word. Who they are is not: the \
                 gateway writes that in `stamps.emitter`.";
              String
                "The domain is each channel that writes (`effect.writes`) and \
                 each other whose payload names its emitter \
                 (`stamps.emitter`), but for those nobody may emit \
                 (`mayEmit.nobody`): the channels that can be somebody's act. \
                 Each is in `takes`, or in `takesNone` under the reason it \
                 takes none. The compiler refuses one that is in neither, a \
                 payload that lacks the field where its channel takes one, and \
                 one that has it where its channel takes none — there is no \
                 default.";
              String
                "An upload is not on the bus, and states its instrument in its \
                 form: ResourceUpload, RepresentationFields and MessageUpload \
                 each have the same field, as text. A text given to a model \
                 has none: it is one text, whoever sends it.";
            ];
          field = fst Definitions_schemas.Instrument.on_command;
          takes =
            [
              "bind:update-body";
              "conversation:call-tools";
              "conversation:end-run";
              "conversation:return-tool";
              "conversation:start-run";
              "frame:add-entity-type";
              "frame:add-tag-schema";
              "job:complete";
              "job:fail";
              "job:start";
              "mark:archive";
              "mark:commit";
              "mark:create-request";
              "mark:delete";
              "mark:name-conversation";
              "mark:unarchive";
              "mark:update-entity-types";
              "yield:add-turn";
              "yield:clone-create";
              "yield:clone-persist";
              "yield:create";
              "yield:update";
            ];
          takes_none =
            [
              {
                why =
                  "It moves a job in the dispatcher's queue, and no event \
                   records it. What the log holds of a job, it holds by the \
                   worker's `job:start`, `job:complete` and `job:fail`, which \
                   each take one, and by the dispatcher's `job:assign` and \
                   `job:conclude`.";
                channels =
                  [
                    "job:ask";
                    "job:cancel";
                    "job:cancel-requested";
                    "job:checkpoint";
                    "job:claim";
                    "job:create";
                    "job:report-progress";
                  ];
              };
              {
                why =
                  "It is the dispatcher's account of what became of a job. The \
                   dispatcher does none of the job's work, and whom it is for, \
                   who held it and who cancelled it is in the payload.";
                channels =
                  [ "job:announce"; "job:append"; "job:assign"; "job:conclude" ];
              };
              {
                why =
                  "It asks a service to make again what the service derives \
                   from the record, and no event records it.";
                channels = [ "weave:rebuild" ];
              };
              {
                why =
                  "An annotation's body is changed by `bind:update-body`, \
                   which takes one. Nobody sends this.";
                channels = [ "mark:update-body" ];
              };
            ];
        };
      trace =
        {
          meaning =
            "The field of a relayed frame's payload that carries the trace the \
             frame was published under: a \
             definitions/schemas/client/types/trace_carrier.ml: W3C's \
             `traceparent` and, when it has one, `tracestate`. A frame the \
             gateway relays over the stream has no headers of its own, so the \
             gateway writes the field on its payload, and a receiver takes it \
             off before the payload is delivered and continues the trace from \
             it. No payload schema declares it, and no subscriber sees it. An \
             emit carries its trace in its request's `traceparent` header, and \
             its payload carries no such field.";
          field = "_trace";
        };
      stamps =
        {
          meaning =
            "The member of an emitted payload that names who emitted it, which \
             the gateway writes on every payload `POST /bus/emit` takes, after \
             its schema has held it and in place of anything the emitter put \
             there: the DID the gateway names the emitter by \
             (definitions/tables/principals/cases.ml). A failure frame the \
             gateway delivers itself does not carry it.";
          emitter = "_userId";
        };
    }
