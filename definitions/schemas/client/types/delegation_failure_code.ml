open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DelegationFailureCode"
    (Author.schema ~title:"DelegationFailureCode"
       ~description:
         "Why a delegated job's follower ended without its result: how the job \
          ended (`job`, contract/JOBS.md § Following a job), or why a request \
          of the follower failed (`busRequest`, `transport`). Each SDK's \
          errors of those vocabularies carry it, as each states them."
       ~type_:[ String ]
       ~codes:[ "job"; "busRequest"; "transport" ]
       ())
