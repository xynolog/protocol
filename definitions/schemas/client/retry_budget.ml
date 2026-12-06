open Xynolog_protocol_schema

let v =
  Author.schema_file "client" "RetryBudget"
    (Author.schema ~title:"RetryBudget"
       ~description:
         "A retry budget: how many `attempts` are allowed, with a backoff that \
          starts at `initialDelayMs` and doubles to `maxDelayMs`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "attempts",
             Author.schema ~description:"How many attempts the budget allows."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "initialDelayMs",
             Author.schema
               ~description:
                 "The delay before the second attempt, in milliseconds."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "maxDelayMs",
             Author.schema
               ~description:
                 "The longest delay between attempts, in milliseconds."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "attempts"; "initialDelayMs"; "maxDelayMs" ]
       ~additional_properties:(Boolean_schema false) ())
