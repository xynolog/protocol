open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "StackStopResult"
    (Author.schema ~title:"StackStopResult"
       ~description:
         "A stop that ran to its end: what status reads afterwards. A stop \
          that failed is an error."
       ~type_:[ Object ]
       ~properties:
         [
           ( "dryRun",
             Author.schema ~description:"Whether the stop stopped nothing."
               ~type_:[ Boolean ] () );
           ( "knowledgeBases",
             Author.schema
               ~description:
                 "The knowledge bases still recorded, as status reads them \
                  after the stop. Absent from a dry run."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Knowledge_base_status.v) ())
               () );
           ( "shared",
             Author.schema
               ~description:
                 "The shared services, as status reads them after the stop. \
                  Absent from a dry run."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Service_status.v) ())
               () );
         ]
       ~required:[ "dryRun" ] ~additional_properties:(Boolean_schema false) ())
