open Xynolog_protocol_schema

let store ~description =
  Author.schema ~ref_:(Author.ref Librarian_store_asked.v) ~description ()

let model ~description =
  Author.schema ~ref_:(Author.ref Librarian_model_asked.v) ~description ()

let v =
  Author.schema_file "librarian" "LibrarianHealth"
    (Author.schema
       ~description:
         "The Librarian's health answer (LIBRARIAN.md § Health): six members, \
          each from what the Librarian holds, for it asks nothing of the \
          gateway, its stores or its models to answer. `status` is `ok` \
          whenever it answers, and says what else is so in the members beside \
          it. Its port opens last, after it has begun to take requests from \
          the bus, so a Librarian whose health answers has begun to answer."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "kb",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:
                 "The DID of the knowledge base it serves: the one its \
                  document names, which that knowledge base said it is before \
                  the Librarian reached its stores."
               () );
           ( "actors",
             Author.schema
               ~description:"The two actors it runs, `matcher` and `gatherer`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ]
                    ~enum:
                      [ String_literal "matcher"; String_literal "gatherer" ]
                    ())
               ~min_items:2 ~unique_items:true () );
           ( "stream",
             Author.schema
               ~ref_:(Author.ref Connection_state.v)
               ~description:
                 "The state of its own stream of the bus, one of \
                  definitions/tables/client/connection_states.ml's. Requests \
                  reach it while it is `open`."
               () );
           ( "stores",
             Author.schema
               ~description:
                 "How the last thing it asked of each of its stores ended."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("graph", store ~description:"Its graph database.");
                   ( "vectors",
                     store
                       ~description:
                         "Its vector index. One that says it has no such \
                          collection answered." );
                 ]
               ~required:[ "graph"; "vectors" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "models",
             Author.schema
               ~description:
                 "How the last thing it asked of each of its models ended."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "embedding",
                     model
                       ~description:
                         "The model that makes the vector of a search's words, \
                          by its last embedding." );
                   ( "matcher",
                     model
                       ~description:
                         "The model that scores the candidates of a reference, \
                          by its last generation." );
                   ( "gatherer",
                     model
                       ~description:
                         "The model that writes what a gather and a summary \
                          carry, by its last generation." );
                 ]
               ~required:[ "embedding"; "matcher"; "gatherer" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "status"; "kb"; "actors"; "stream"; "stores"; "models" ]
       ~additional_properties:(Boolean_schema false) ())
