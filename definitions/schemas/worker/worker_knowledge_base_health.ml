open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerKnowledgeBaseHealth"
    (Author.schema
       ~description:
         "One knowledge base the worker serves, as its health says it. `did` \
          and `engines` are there while it is `working`, and only then."
       ~type_:[ Object ]
       ~properties:
         [
           ( "domain",
             Author.schema ~description:"The entry's `domain`."
               ~type_:[ String ] ~min_length:1 () );
           ( "state",
             Author.schema
               ~description:
                 "`starting`: signing in, opening its stream, confirming it, \
                  or waiting to start again. `working`: confirmed, its engines \
                  claiming. `refused`: refused, until the service is started \
                  again."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "starting";
                   String_literal "working";
                   String_literal "refused";
                 ]
               () );
           ( "did",
             Author.schema
               ~description:
                 "The agent's DID at this knowledge base, as its gateway named \
                  it."
               ~type_:[ String ] ~min_length:1 () );
           ( "engines",
             Author.schema
               ~description:
                 "One entry for each of the entry's engines, in its order."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Worker_engine_health.v) ())
               ~min_items:1 () );
         ]
       ~required:[ "domain"; "state" ]
       ~additional_properties:(Boolean_schema false) ())
