open Xynolog_protocol_schema

let v =
  Author.component "JobProgressCompleteCreated"
    (Author.schema ~description:"Terminal success summary." ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "complete-created" ]
               () );
           ( "count",
             Author.schema ~description:"How many annotations were created"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "motivation",
             Author.schema ~ref_:(Author.ref Motivation.v)
               ~description:
                 "The motivation of the job, and so of what it created. A \
                  client words it in its own language."
               () );
         ]
       ~required:[ "code"; "count"; "motivation" ]
       ())
