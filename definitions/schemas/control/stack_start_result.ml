open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "StackStartResult"
    (Author.schema ~title:"StackStartResult"
       ~description:
         "A start that ran to its end: the stack as status reads it \
          afterwards. A start that failed is an error, whatever it started \
          before it did; its progress lines say what it did."
       ~type_:[ Object ]
       ~properties:
         [
           ( "dryRun",
             Author.schema ~description:"Whether the start ran nothing."
               ~type_:[ Boolean ] () );
           ( "knowledgeBase",
             Author.schema
               ~ref_:(Author.ref Knowledge_base_status.v)
               ~description:
                 "The started knowledge base's stack, as status reads it after \
                  the start. Absent from a dry run, and from a start of \
                  services no knowledge base owns."
               () );
           ( "shared",
             Author.schema
               ~description:
                 "The shared services, as status reads them after the start. \
                  Absent from a dry run."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Service_status.v) ())
               () );
         ]
       ~required:[ "dryRun" ] ~additional_properties:(Boolean_schema false) ())
