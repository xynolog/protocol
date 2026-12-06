open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Bus_registry

let v =
  Author.table "bus" "registry" ~stamp
    {
      comment =
        "AUTHORITY for the Xynolog event bus: channels, their payloads, and \
         the request/reply operations. Every SDK's channel table is generated \
         from this file — edit here, then run `make generate` in sdk, whose \
         consumer-owned generator writes every SDK's. Payload schemas \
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
         paragraphs, each a text or a list of `items`. The reader in reader/ \
         holds it to that.";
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
              "mark:added";
              "mark:removed";
              "mark:body-updated";
              "mark:entity-tag-added";
              "mark:entity-tag-removed";
              "mark:archived";
              "mark:unarchived";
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
              "job:completed";
              "job:failed";
              "job:start";
              "job:assign";
              "job:report-progress";
              "job:complete";
              "job:fail";
              "job:checkpoint";
              "job:queued";
              "job:cancel-requested";
              "job:cancel";
              "job:limits-requested";
              "job:limits-result";
              "job:limits-failed";
              "job:status-requested";
              "job:create";
              "job:claim";
              "job:status-result";
              "job:status-failed";
              "job:created";
              "job:create-failed";
              "job:claimed";
              "job:claim-failed";
              "job:cancel-ok";
              "job:cancel-failed";
              "weave:applied";
              "smelt:settled";
              "weave:rebuild";
              "weave:rebuild-ok";
              "weave:rebuild-failed";
              "smelt:rebuild-anchors";
              "smelt:rebuild-anchors-ok";
              "smelt:rebuild-anchors-failed";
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
              "mark:added";
              "mark:removed";
              "mark:body-updated";
              "mark:entity-tag-added";
              "mark:entity-tag-removed";
              "frame:entity-type-added";
              "frame:tag-schema-added";
              "mark:archived";
              "mark:unarchived";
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
              "job:completed";
              "job:failed";
              "job:start";
              "job:assign";
              "job:report-progress";
              "job:complete";
              "job:fail";
              "job:checkpoint";
              "job:queued";
              "job:cancel-requested";
              "job:cancel";
              "job:limits-requested";
              "job:limits-result";
              "job:limits-failed";
              "job:status-requested";
              "job:create";
              "job:claim";
              "job:status-result";
              "job:status-failed";
              "job:created";
              "job:create-failed";
              "job:claimed";
              "job:claim-failed";
              "job:cancel-ok";
              "job:cancel-failed";
              "settings:theme-changed";
              "settings:line-numbers-toggled";
              "settings:locale-changed";
              "settings:hover-delay-changed";
              "weave:applied";
              "smelt:settled";
              "weave:rebuild";
              "weave:rebuild-ok";
              "weave:rebuild-failed";
              "smelt:rebuild-anchors";
              "smelt:rebuild-anchors-ok";
              "smelt:rebuild-anchors-failed";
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
              shape = "storedEvent";
              event = "yield:created";
              payload = "ResourceCreatedPayload";
              enriched = None;
              system = None;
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
              shape = "storedEvent";
              event = "yield:cloned";
              payload = "ResourceClonedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:updated";
              shape = "storedEvent";
              event = "yield:updated";
              payload = "ResourceUpdatedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:moved";
              shape = "storedEvent";
              event = "yield:moved";
              payload = "ResourceMovedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:representation-added";
              shape = "storedEvent";
              event = "yield:representation-added";
              payload = "RepresentationAddedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "yield:representation-removed";
              shape = "storedEvent";
              event = "yield:representation-removed";
              payload = "RepresentationRemovedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:create";
              shape = "schema";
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
              shape = "schema";
              schema = "YieldClonePersistCommand";
              validate = Some "YieldClonePersistCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:update";
              shape = "schema";
              schema = "YieldUpdateCommand";
              validate = Some "YieldUpdateCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Void
            {
              channel = "yield:clone";
              shape = "void";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Schema
            {
              channel = "yield:clone-token-requested";
              shape = "schema";
              schema = "YieldCloneTokenRequest";
              validate = Some "YieldCloneTokenRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-resource-requested";
              shape = "schema";
              schema = "YieldCloneResourceRequest";
              validate = Some "YieldCloneResourceRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-create";
              shape = "schema";
              schema = "YieldCloneCreateCommand";
              validate = Some "YieldCloneCreateCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:create-ok";
              shape = "schema";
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
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-persist-ok";
              shape = "schema";
              schema = "YieldClonePersistOk";
              validate = Some "YieldClonePersistOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-persist-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "yield:update-ok";
              shape = "schema";
              schema = "YieldUpdateOk";
              validate = Some "YieldUpdateOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:update-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Envelope
            {
              channel = "yield:clone-token-generated";
              shape = "envelope";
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
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Envelope
            {
              channel = "yield:clone-resource-result";
              shape = "envelope";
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
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "yield:clone-created";
              shape = "schema";
              schema = "YieldCloneCreated";
              validate = Some "YieldCloneCreated";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "yield:clone-create-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Stored_event
            {
              channel = "mark:added";
              shape = "storedEvent";
              event = "mark:added";
              payload = "AnnotationAddedPayload";
              enriched = Some true;
              system = None;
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
              shape = "storedEvent";
              event = "mark:removed";
              payload = "AnnotationRemovedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:body-updated";
              shape = "storedEvent";
              event = "mark:body-updated";
              payload = "AnnotationBodyUpdatedPayload";
              enriched = Some true;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:entity-tag-added";
              shape = "storedEvent";
              event = "mark:entity-tag-added";
              payload = "EntityTagChangedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:entity-tag-removed";
              shape = "storedEvent";
              event = "mark:entity-tag-removed";
              payload = "EntityTagChangedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:archived";
              shape = "storedEvent";
              event = "mark:archived";
              payload = "ResourceArchivedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "mark:unarchived";
              shape = "storedEvent";
              event = "mark:unarchived";
              payload = "ResourceUnarchivedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:create-request";
              shape = "schema";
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
              shape = "schema";
              schema = "MarkDeleteCommand";
              validate = Some "MarkDeleteCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:update-body";
              shape = "schema";
              schema = "MarkUpdateBodyCommand";
              validate = Some "MarkUpdateBodyCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:archive";
              shape = "schema";
              schema = "MarkArchiveCommand";
              validate = Some "MarkArchiveCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:unarchive";
              shape = "schema";
              schema = "MarkUnarchiveCommand";
              validate = Some "MarkUnarchiveCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:update-entity-types";
              shape = "schema";
              schema = "MarkUpdateEntityTypesCommand";
              validate = Some "MarkUpdateEntityTypesCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:create-ok";
              shape = "schema";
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
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:commit";
              shape = "schema";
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
              shape = "schema";
              schema = "MarkCommitOk";
              validate = Some "MarkCommitOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:commit-failed";
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:delete-ok";
              shape = "schema";
              schema = "MarkDeleteOk";
              validate = Some "MarkDeleteOk";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:delete-failed";
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "mark:archive-ok";
              shape = "empty";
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
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "mark:unarchive-ok";
              shape = "empty";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:unarchive-failed";
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "mark:update-entity-types-ok";
              shape = "empty";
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
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:body-update-failed";
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:requested";
              shape = "schema";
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
              shape = "schema";
              schema = "MarkSubmitEvent";
              validate = Some "MarkSubmitEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "mark:delegate-timeout";
              shape = "schema";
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
              shape = "schema";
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
              shape = "schema";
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
              shape = "schema";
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
              shape = "storedEvent";
              event = "frame:entity-type-added";
              payload = "EntityTypeAddedPayload";
              enriched = None;
              system = Some true;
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
                                "Domain events (branded — system of record). \
                                 System-level: no resourceId.";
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
              shape = "storedEvent";
              event = "frame:tag-schema-added";
              payload = "TagSchemaAddedPayload";
              enriched = None;
              system = Some true;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:add-entity-type";
              shape = "schema";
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
              shape = "schema";
              schema = "FrameAddTagSchemaCommand";
              validate = Some "FrameAddTagSchemaCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "frame:entity-type-add-ok";
              shape = "empty";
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
                                "Command results — `*-add-ok` / `*-add-failed` \
                                 are correlation-keyed replies for the SDK's \
                                 confirmed `Bus.request` writes (both \
                                 bridged). In-process callers \
                                 (bootstrap/replay/import) instead race the \
                                 `frame:*-added` domain event and don't await \
                                 `*-add-ok`.";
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
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "frame:tag-schema-add-ok";
              shape = "empty";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "frame:tag-schema-add-failed";
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "principal:profiled";
              shape = "storedEvent";
              event = "principal:profiled";
              payload = "PrincipalProfiledPayload";
              enriched = None;
              system = Some true;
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
                             NAME it has had, system-level like the frame \
                             vocabulary. Never read by provenance: every \
                             artifact joins on the DID, and names are resolved \
                             from the projection when a record is READ.";
                        };
                      String;
                      Comment
                        {
                          comment =
                            [
                              String
                                "Domain event (branded — system of record). \
                                 System-level: no resourceId.";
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
              shape = "schema";
              schema = "PrincipalProfileCommand";
              validate = Some "PrincipalProfileCommand";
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
                                "Command — what a principal is called: emitted \
                                 by the gateway from a token's name, or by a \
                                 principal of itself. The gateway stamps the \
                                 sender's DID.";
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
              shape = "schema";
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
              shape = "schema";
              schema = "BindUpdateBodyCommand";
              validate = Some "BindUpdateBodyCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "bind:body-updated";
              shape = "schema";
              schema = "BindBodyUpdated";
              validate = Some "BindBodyUpdated";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "bind:body-update-failed";
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:search-requested";
              shape = "schema";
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
              shape = "schema";
              schema = "MatchSearchResult";
              validate = Some "MatchSearchResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:search-failed";
              shape = "schema";
              schema = "MatchSearchFailed";
              validate = Some "MatchSearchFailed";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:resources-requested";
              shape = "schema";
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
              shape = "schema";
              schema = "MatchResourcesResult";
              validate = Some "MatchResourcesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:resources-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:limits-requested";
              shape = "schema";
              schema = "InferenceLimitsRequest";
              validate = Some "InferenceLimitsRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:limits-result";
              shape = "schema";
              schema = "InferenceLimitsResult";
              validate = Some "InferenceLimitsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "match:limits-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:requested";
              shape = "schema";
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
              shape = "schema";
              schema = "GatherAnnotationComplete";
              validate = Some "GatherAnnotationComplete";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:failed";
              shape = "schema";
              schema = "GatherFailed";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "GatherFailed" };
            };
          Schema
            {
              channel = "gather:resource-requested";
              shape = "schema";
              schema = "GatherResourceRequest";
              validate = Some "GatherResourceRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:resource-complete";
              shape = "schema";
              schema = "GatherResourceComplete";
              validate = Some "GatherResourceComplete";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:resource-failed";
              shape = "schema";
              schema = "GatherResourceFailed";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "GatherResourceFailed" };
            };
          Schema
            {
              channel = "gather:summary-requested";
              shape = "schema";
              schema = "GatherSummaryRequest";
              validate = Some "GatherSummaryRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Envelope
            {
              channel = "gather:summary-result";
              shape = "envelope";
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
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "gather:referenced-by-requested";
              shape = "schema";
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
              shape = "schema";
              schema = "GatherReferencedByResult";
              validate = Some "GatherReferencedByResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:referenced-by-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:limits-requested";
              shape = "schema";
              schema = "InferenceLimitsRequest";
              validate = Some "InferenceLimitsRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:limits-result";
              shape = "schema";
              schema = "InferenceLimitsResult";
              validate = Some "InferenceLimitsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "gather:limits-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resource-requested";
              shape = "schema";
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
              shape = "schema";
              schema = "BrowseResourceResult";
              validate = Some "BrowseResourceResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resource-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "browse:resources-requested";
              shape = "schema";
              schema = "BrowseResourcesRequest";
              validate = Some "BrowseResourcesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resources-result";
              shape = "schema";
              schema = "BrowseResourcesResult";
              validate = Some "BrowseResourcesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resources-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-requested";
              shape = "schema";
              schema = "BrowseAnnotationRequest";
              validate = Some "BrowseAnnotationRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-result";
              shape = "schema";
              schema = "BrowseAnnotationResult";
              validate = Some "BrowseAnnotationResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:events-requested";
              shape = "schema";
              schema = "BrowseEventsRequest";
              validate = Some "BrowseEventsRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:events-result";
              shape = "schema";
              schema = "BrowseEventsResult";
              validate = Some "BrowseEventsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:events-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-history-requested";
              shape = "schema";
              schema = "BrowseAnnotationHistoryRequest";
              validate = Some "BrowseAnnotationHistoryRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-history-result";
              shape = "schema";
              schema = "BrowseAnnotationHistoryResult";
              validate = Some "BrowseAnnotationHistoryResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:annotation-history-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-types-requested";
              shape = "schema";
              schema = "BrowseEntityTypesRequest";
              validate = Some "BrowseEntityTypesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-types-result";
              shape = "schema";
              schema = "BrowseEntityTypesResult";
              validate = Some "BrowseEntityTypesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-types-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:tag-schemas-requested";
              shape = "schema";
              schema = "BrowseTagSchemasRequest";
              validate = Some "BrowseTagSchemasRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:tag-schemas-result";
              shape = "schema";
              schema = "BrowseTagSchemasResult";
              validate = Some "BrowseTagSchemasResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:tag-schemas-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:engines-requested";
              shape = "schema";
              schema = "BrowseEnginesRequest";
              validate = Some "BrowseEnginesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:engines-result";
              shape = "schema";
              schema = "BrowseEnginesResult";
              validate = Some "BrowseEnginesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:engines-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:profiles-requested";
              shape = "schema";
              schema = "BrowseProfilesRequest";
              validate = Some "BrowseProfilesRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:profiles-result";
              shape = "schema";
              schema = "BrowseProfilesResult";
              validate = Some "BrowseProfilesResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:profiles-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:kb-requested";
              shape = "schema";
              schema = "BrowseKbRequest";
              validate = Some "BrowseKbRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:kb-result";
              shape = "schema";
              schema = "BrowseKbResult";
              validate = Some "BrowseKbResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:kb-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:directory-requested";
              shape = "schema";
              schema = "BrowseDirectoryRequest";
              validate = Some "BrowseDirectoryRequest";
              docs = { lead = [ String ]; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:directory-result";
              shape = "schema";
              schema = "BrowseDirectoryResult";
              validate = Some "BrowseDirectoryResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:directory-failed";
              shape = "schema";
              schema = "BrowseDirectoryFailed";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "BrowseDirectoryFailed" };
            };
          Schema
            {
              channel = "browse:click";
              shape = "schema";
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
              shape = "schema";
              schema = "BrowseResourceOpenEvent";
              validate = Some "BrowseResourceOpenEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:resource-viewed";
              shape = "schema";
              schema = "BrowseResourceViewedEvent";
              validate = Some "BrowseResourceViewedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "browse:entity-type-clicked";
              shape = "schema";
              schema = "BrowseEntityTypeClickedEvent";
              validate = Some "BrowseEntityTypeClickedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "panel:toggle";
              shape = "schema";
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
              shape = "schema";
              schema = "BrowsePanelOpenEvent";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Void
            {
              channel = "panel:close";
              shape = "void";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Void
            {
              channel = "shell:sidebar-toggle";
              shape = "void";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Schema
            {
              channel = "tabs:close";
              shape = "schema";
              schema = "BrowseResourceCloseEvent";
              validate = Some "BrowseResourceCloseEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "tabs:reorder";
              shape = "schema";
              schema = "BrowseResourceReorderEvent";
              validate = Some "BrowseResourceReorderEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "nav:link-clicked";
              shape = "schema";
              schema = "BrowseLinkClickedEvent";
              validate = Some "BrowseLinkClickedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "nav:push";
              shape = "schema";
              schema = "BrowseRouterPushEvent";
              validate = Some "BrowseRouterPushEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "nav:external";
              shape = "schema";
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
              shape = "schema";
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
              shape = "schema";
              schema = "BeckonFocusEvent";
              validate = Some "BeckonFocusEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "beckon:sparkle";
              shape = "schema";
              schema = "BeckonSparkleEvent";
              validate = Some "BeckonSparkleEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:started";
              shape = "storedEvent";
              event = "job:started";
              payload = "JobStartedPayload";
              enriched = None;
              system = None;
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
              shape = "storedEvent";
              event = "job:assigned";
              payload = "JobAssignedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:completed";
              shape = "storedEvent";
              event = "job:completed";
              payload = "JobCompletedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Stored_event
            {
              channel = "job:failed";
              shape = "storedEvent";
              event = "job:failed";
              payload = "JobFailedPayload";
              enriched = None;
              system = None;
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:start";
              shape = "schema";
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
              shape = "schema";
              schema = "JobAssignCommand";
              validate = Some "JobAssignCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:report-progress";
              shape = "schema";
              schema = "JobReportProgressCommand";
              validate = Some "JobReportProgressCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:complete";
              shape = "schema";
              schema = "JobCompleteCommand";
              validate = Some "JobCompleteCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:fail";
              shape = "schema";
              schema = "JobFailCommand";
              validate = Some "JobFailCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:checkpoint";
              shape = "schema";
              schema = "JobCheckpointCommand";
              validate = Some "JobCheckpointCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:queued";
              shape = "schema";
              schema = "JobQueuedEvent";
              validate = Some "JobQueuedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:cancel-requested";
              shape = "schema";
              schema = "JobCancelRequest";
              validate = Some "JobCancelRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:cancel";
              shape = "schema";
              schema = "JobCancelCommand";
              validate = Some "JobCancelCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:limits-requested";
              shape = "schema";
              schema = "InferenceLimitsRequest";
              validate = Some "InferenceLimitsRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:limits-result";
              shape = "schema";
              schema = "InferenceLimitsResult";
              validate = Some "InferenceLimitsResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:limits-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:status-requested";
              shape = "schema";
              schema = "JobStatusRequest";
              validate = Some "JobStatusRequest";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:create";
              shape = "schema";
              schema = "JobCreateCommand";
              validate = Some "JobCreateCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:claim";
              shape = "schema";
              schema = "JobClaimCommand";
              validate = Some "JobClaimCommand";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:status-result";
              shape = "schema";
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
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "job:created";
              shape = "schema";
              schema = "JobCreatedResult";
              validate = Some "JobCreatedResult";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:create-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:claimed";
              shape = "schema";
              schema = "JobClaimedResult";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "job:claim-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Envelope
            {
              channel = "job:cancel-ok";
              shape = "envelope";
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
              shape = "schema";
              schema = "CommandError";
              validate = Some "CommandError";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "weave:applied";
              shape = "schema";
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
              shape = "schema";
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
                                 decision. Consumed by the process-local \
                                 `SmeltProgress` folds behind the gather and \
                                 anchored-text barriers. This is the Smelter's \
                                 single outbound signal.";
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
              shape = "schema";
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
              shape = "empty";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "no fields" };
            };
          Schema
            {
              channel = "weave:rebuild-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "smelt:rebuild-anchors";
              shape = "schema";
              schema = "SmeltRebuildAnchorsCommand";
              validate = Some "SmeltRebuildAnchorsCommand";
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
                                "Command — rebuild anchored-text artifacts by \
                                 re-running extraction (every geometry-capable \
                                 resource when resourceId is absent, one when \
                                 present). Served by the Smelter, serialized, \
                                 never destructive, and with ZERO embedding \
                                 calls — only the derived map is re-made. \
                                 Correlated request/reply via BUS_OPERATIONS.";
                            ];
                        };
                    ];
                  trailing = "";
                };
              schema_docs = { lead = []; trailing = "" };
            };
          Empty
            {
              channel = "smelt:rebuild-anchors-ok";
              shape = "empty";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "no fields" };
            };
          Schema
            {
              channel = "smelt:rebuild-anchors-failed";
              shape = "schema";
              schema = "CommandError";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "CommandError" };
            };
          Schema
            {
              channel = "settings:theme-changed";
              shape = "schema";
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
              shape = "void";
              validate = None;
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "void" };
            };
          Schema
            {
              channel = "settings:locale-changed";
              shape = "schema";
              schema = "SettingsLocaleChangedEvent";
              validate = Some "SettingsLocaleChangedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "settings:hover-delay-changed";
              shape = "schema";
              schema = "SettingsHoverDelayChangedEvent";
              validate = Some "SettingsHoverDelayChangedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "bus:resume-gap";
              shape = "schema";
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
              shape = "schema";
              schema = "SessionJoinedEvent";
              validate = Some "SessionJoinedEvent";
              docs = { lead = []; trailing = "" };
              schema_docs = { lead = []; trailing = "" };
            };
          Schema
            {
              channel = "session:left";
              shape = "schema";
              schema = "SessionLeftEvent";
              validate = Some "SessionLeftEvent";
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
            request = "job:status-requested";
            result = "job:status-result";
            failure = "job:status-failed";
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
            request = "smelt:rebuild-anchors";
            result = "smelt:rebuild-anchors-ok";
            failure = "smelt:rebuild-anchors-failed";
            answered_by = Smelter;
            docs =
              {
                lead =
                  [
                    String;
                    Section { section = "SMELT" };
                    Comment
                      {
                        comment =
                          [
                            String
                              "Anchored-text rebuild, served by the Smelter";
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
              String
                "Authoritative map from bus channel to OpenAPI schema name.";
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
                       `StoredEvent` wrappers, `void` UI signals, and inline \
                       wrapper types (e.g. `{ response: T }`). These are not \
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
              "job:completed";
              "job:failed";
              "mark:body-update-failed";
              "principal:profiled";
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
              "job:completed";
              "job:failed";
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
                "The domain is exactly the EMITTABLE set: an operation's \
                 request, or a `kind: command`. Inbound replies, broadcast \
                 events and in-process UI signals are absent because nobody \
                 emits them at the gateway, so the question does not arise. \
                 Every emittable channel names one side or the other and the \
                 generator refuses — there is no default.";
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
              "frame:add-entity-type";
              "frame:add-tag-schema";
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
              "mark:unarchive";
              "mark:update-body";
              "mark:update-entity-types";
              "principal:profile";
              "smelt:rebuild-anchors";
              "weave:rebuild";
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
              "match:limits-requested";
              "match:resources-requested";
              "match:search-requested";
              "yield:clone-resource-requested";
              "yield:clone-token-requested";
            ];
        };
      trace =
        {
          meaning =
            "The field of a relayed frame's payload that carries the trace the \
             frame was published under: a client/types/TraceCarrier.json: \
             W3C's `traceparent` and, when it has one, `tracestate`. A frame \
             the gateway relays over the stream has no headers of its own, so \
             the gateway writes the field on its payload, and a receiver takes \
             it off before the payload is delivered and continues the trace \
             from it. No payload schema declares it, and no subscriber sees \
             it. An emit carries its trace in its request's `traceparent` \
             header, and its payload carries no such field.";
          field = "_trace";
        };
      stamps =
        {
          meaning =
            "The members of an emitted payload that name who emitted it, which \
             the gateway writes on every payload `POST /bus/emit` takes, after \
             its schema has held it and in place of anything the emitter put \
             there. `emitter` holds the DID the gateway names the emitter by \
             (principals/cases.json). `roles` holds the roles of the emitter's \
             token, and is written only when the token holds any: a payload \
             whose emitter's token holds none carries no such member. A \
             failure frame the gateway delivers itself carries neither.";
          emitter = "_userId";
          roles = "_roles";
        };
    }
