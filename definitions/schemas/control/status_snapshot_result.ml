open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "StatusSnapshotResult"
    (Author.schema ~title:"StatusSnapshotResult"
       ~description:
         "What xynolog status reports: each knowledge base with its own \
          services, and each service the knowledge bases share, once, with the \
          knowledge bases it serves."
       ~type_:[ Object ]
       ~properties:
         [
           ( "knowledgeBases",
             Author.schema
               ~description:
                 "The target's stack; with no target, the stack of the \
                  knowledge base the control server stands in, else every \
                  recorded one."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Knowledge_base_status.v) ())
               () );
           ( "shared",
             Author.schema
               ~description:
                 "The services every knowledge base shares, group by group, \
                  and those the machine serves for the knowledge bases that \
                  name them."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Service_status.v) ())
               () );
         ]
       ~required:[ "knowledgeBases"; "shared" ]
       ~additional_properties:(Boolean_schema false) ())
