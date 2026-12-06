open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerHealth"
    (Author.schema
       ~description:
         "The Worker service's health answer (WORKER-SERVICE H1). It answers \
          only once a knowledge base of its document is confirmed, so a 200 \
          means it is working somewhere."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "knowledgeBases",
             Author.schema
               ~description:
                 "One entry for each of the document's `knowledgeBases`, in \
                  its order."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:(Author.ref Worker_knowledge_base_health.v)
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "status"; "knowledgeBases" ]
       ~additional_properties:(Boolean_schema false) ())
