open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "MachineWorker"
    (Author.schema ~title:"MachineWorker"
       ~description:
         "One worker this machine can run, and the knowledge bases here it can \
          serve. Whether it runs is its service's, in status.snapshot."
       ~type_:[ Object ]
       ~properties:
         [
           ("name", Author.schema ~ref_:(Author.ref Worker_name.v) ());
           ( "definedBy",
             Author.schema
               ~description:
                 "Whose file states its models. machine: this machine's \
                  WorkerPool document, which gives it the same models \
                  everywhere. knowledge-base: each knowledge base's own \
                  Inference document. The worker local does a knowledge base's \
                  jobs with the document its stack starts on, and any other \
                  with the document of its own name, where the stack starts on \
                  another."
               ~type_:[ String ]
               ~enum:
                 [ String_literal "machine"; String_literal "knowledge-base" ]
               () );
           ( "knowledgeBases",
             Author.schema
               ~description:
                 "Each knowledge base it serves or can be switched on for. \
                  Empty: there is none."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Worker_knowledge_base.v) ())
               () );
         ]
       ~required:[ "name"; "definedBy"; "knowledgeBases" ]
       ~additional_properties:(Boolean_schema false) ())
