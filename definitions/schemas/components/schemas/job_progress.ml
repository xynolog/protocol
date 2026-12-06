open Xynolog_protocol_schema

let v =
  Author.component "JobProgress"
    (Author.schema
       ~description:
         "Progress report from a running job. The required field is \
          `percentage`; `message` carries the coded phase and the rest are \
          optional job-shape fields. This is the single progress shape for \
          every job type — annotation workers and generation alike. \
          Terminality is signalled on `job:complete` / `job:fail`, not here. A \
          flow that iterates a user-chosen list (entity types for references, \
          categories for tags) reports its position as one \
          `current`/`processed`/`total` triple, the same shape for both, so a \
          client never needs to know which flow it is drawing."
       ~type_:[ Object ]
       ~properties:
         [
           ( "percentage",
             Author.schema ~description:"Completion percentage (0-100)"
               ~type_:[ Number ] () );
           ( "message",
             Author.schema
               ~ref_:(Author.ref Job_progress_message.v)
               ~description:
                 "What the job is doing right now, as a code plus typed \
                  params; the client renders the sentence. Optional: pure \
                  percentage heartbeats carry none, and consumers render \
                  nothing message-shaped when it is absent."
               () );
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Annotation this job is attached to, when applicable. Echoed \
                  inside JobProgress (in addition to the outer command \
                  envelope) so consumers that only see the inner progress \
                  object (e.g. what `yield.delegate` returns) can still route \
                  visual feedback to a specific annotation."
               () );
           ( "current",
             Author.schema
               ~description:
                 "What the run is working on right now. `kind` is a CODE the \
                  client renders a localized name for; `value` is KB data (an \
                  entity type, a tag category) shown verbatim — the same split \
                  as `requestParams`. Absent on flows that iterate nothing, \
                  such as generation."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "kind",
                     Author.schema
                       ~description:
                         "What sort of thing `value` is. Adding a variant \
                          means adding client copy for it in every locale."
                       ~type_:[ String ]
                       ~enum:
                         [
                           String_literal "entity-type";
                           String_literal "category";
                         ]
                       () );
                   ( "value",
                     Author.schema
                       ~description:
                         "The item itself, shown verbatim and never translated."
                       ~type_:[ String ] () );
                 ]
               ~required:[ "kind"; "value" ] () );
           ( "processed",
             Author.schema
               ~description:
                 "Items completed so far, zero-based — the item in `current` \
                  is the one after these. Paired with `total`."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "total",
             Author.schema ~description:"Items this run will process in all."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "entitiesFound",
             Author.schema ~description:"Entities found so far (a linking job)"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "entitiesExpected",
             Author.schema
               ~description:
                 "Cumulative mentions the count-verifier priced across the \
                  pieces accepted so far — the denominator for a real progress \
                  bar (found of ~expected). Approximate by nature (the count \
                  saturates on very large pieces) and monotonically growing \
                  within a run. ABSENT when the provider does not verify \
                  detection yield, or before any piece has been priced: no \
                  claim, never zero."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "entitiesEmitted",
             Author.schema
               ~description:"Annotations emitted so far (a linking job)"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "completedItems",
             Author.schema
               ~description:
                 "Per-item results for the items already finished, for the \
                  UI's completed log. Generic across flows for the same reason \
                  `current` is."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "value",
                          Author.schema ~description:"The item, shown verbatim."
                            ~type_:[ String ] () );
                        ( "foundCount",
                          Author.schema ~description:"Annotations found for it."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "persistedCount",
                          Author.schema
                            ~description:
                              "Annotations actually persisted for it — \
                               post-dedupe and \
                               post-durability-acknowledgement, so it counts \
                               what the event log holds, not what the model \
                               proposed. Beside foundCount this is the \
                               per-unit yield the sizing work is judged by. \
                               Present on flows whose units persist as they \
                               complete (a linking job); the tagging flow \
                               reports the same fact as byCategory on its \
                               result, because its annotations are built after \
                               the per-category loop."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "underReported",
                          Author.schema
                            ~description:
                              "Present only when pieces of this unit were \
                               accepted at the subdivision floor while a count \
                               call said more was present. The unit completed, \
                               but incompletely — this carries the EVIDENCE \
                               (found vs counted, over how many pieces), never \
                               a judgment against any expected yield. Absent \
                               means complete: genuinely absent, not \
                               defaulted."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "pieces",
                                  Author.schema
                                    ~description:
                                      "Floor-accepted pieces in this unit."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "found",
                                  Author.schema
                                    ~description:
                                      "Annotations extraction did find on \
                                       those pieces — every span \
                                       write-time-verified."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "counted",
                                  Author.schema
                                    ~description:
                                      "Mentions the count calls reported \
                                       across those pieces (approximate by \
                                       nature)."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                              ]
                            ~required:[ "pieces"; "found"; "counted" ]
                            () );
                      ]
                    ~required:[ "value"; "foundCount" ] ())
               () );
           ( "requestParams",
             Author.schema
               ~description:
                 "Echoed job parameters for display in the progress UI. \
                  `label` is a CODE, not a sentence — the client owns the \
                  wording, same rule as the progress message. `value` is the \
                  user's own input (an entity-type list, their instructions) \
                  and is deliberately NOT translated: it is their words, not \
                  ours."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "label",
                          Author.schema
                            ~description:
                              "Which parameter this is. The client renders a \
                               localized name for it."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "entity-types";
                                String_literal "instructions";
                                String_literal "tone";
                                String_literal "density";
                              ]
                            () );
                        ( "value",
                          Author.schema
                            ~description:"The user's own input, shown verbatim."
                            ~type_:[ String ] () );
                      ]
                    ~required:[ "label"; "value" ] ())
               () );
         ]
       ~required:[ "percentage" ] ())
