open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobPollOptions"
    (Author.schema ~title:"JobPollOptions"
       ~description:
         "How a job's `pollUntilComplete` asks for the job's status: how long \
          it waits between its asks, and how long it goes on asking. A member \
          left out is definitions/tables/client/timing.ml's: `jobPollMs` and \
          `jobPollTimeoutMs`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "everyMs",
             Author.schema
               ~description:
                 "How long it waits between one ask and the next, in \
                  milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "withinMs",
             Author.schema
               ~description:
                 "How long it goes on asking, from its first ask, before it \
                  fails as timed out, in milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~additional_properties:(Boolean_schema false) ())
