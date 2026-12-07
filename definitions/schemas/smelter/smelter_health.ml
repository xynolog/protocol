open Xynolog_protocol_schema

let v =
  Author.schema_file "smelter" "SmelterHealth"
    (Author.schema
       ~description:
         "The Smelter's health answer (SMELTER.md § Health): seven members, \
          each from what the Smelter holds, for it asks nothing of the \
          gateway, its embedding provider or its vector database to answer. \
          `status` is `ok` whenever it answers, and says what else is so in \
          the members beside it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "kb",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:
                 "The DID of the knowledge base it serves: the one its \
                  settings name, which that knowledge base said it is before \
                  the Smelter reached its index."
               () );
           ( "stream",
             Author.schema
               ~ref_:(Author.ref Connection_state.v)
               ~description:
                 "The state of its own stream of the record, one of \
                  definitions/tables/client/connection_states.ml's. Events are \
                  delivered to it while it is `open`."
               () );
           ( "following",
             Author.schema
               ~ref_:(Author.ref Follower_following.v)
               ~description:
                 "How far it has followed the record. Its sweep is also `due` \
                  where its start's reconcile failed."
               () );
           ( "eventsProcessed",
             Author.schema
               ~description:
                 "How many events it has applied since it started: events of \
                  the kinds that do something, and not refused. Neither an \
                  event taken as nothing nor the work of a reconcile or a \
                  rebuild is counted."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "reconcile",
             Author.schema
               ~description:
                 "How far the latest reconcile has got: the pass's `summary` \
                  when it is done, or its `error` when it failed."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "phase",
                     Author.schema ~type_:[ String ]
                       ~enum:
                         [
                           String_literal "pending";
                           String_literal "running";
                           String_literal "done";
                           String_literal "failed";
                         ]
                       () );
                   ( "summary",
                     Author.schema
                       ~ref_:(Author.ref Smelter_reconcile_summary.v)
                       ~description:"What the pass came to." () );
                   ( "error",
                     Author.schema ~description:"Why it failed."
                       ~type_:[ String ] () );
                 ]
               ~required:[ "phase" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "index",
             Author.schema
               ~description:
                 "What the Smelter holds its index to, and what this start did \
                  for that."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "stamp",
                     Author.schema
                       ~description:
                         "The model and the cut it makes an index by."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "embedding",
                             Author.schema
                               ~description:
                                 "The embedding provider's kind and model."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "type",
                                     Author.schema ~type_:[ String ]
                                       ~min_length:1 () );
                                   ( "model",
                                     Author.schema ~type_:[ String ]
                                       ~min_length:1 () );
                                 ]
                               ~required:[ "type"; "model" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ( "chunking",
                             Author.schema
                               ~ref_:(Author.ref Smelter_chunking.v)
                               () );
                         ]
                       ~required:[ "embedding"; "chunking" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "madeAnew",
                     Author.schema
                       ~description:
                         "Whether this start made the index again, as it does \
                          where the index stated another stamp, or none."
                       ~type_:[ Boolean ] () );
                 ]
               ~required:[ "stamp"; "madeAnew" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:
         [
           "status";
           "kb";
           "stream";
           "following";
           "eventsProcessed";
           "reconcile";
           "index";
         ]
       ~additional_properties:(Boolean_schema false) ())
