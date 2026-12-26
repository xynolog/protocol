open Xynolog_protocol_schema

let resource_text = "resource-text"

let v =
  Author.component "JobRule"
    (Author.schema
       ~description:
         "A rule by which the Steward asks for jobs, by its name in \
          definitions/tables/steward/rules.ml. `resource-text`: every resource \
          that is not archived has its text."
       ~type_:[ String ]
       ~enum:[ String_literal resource_text ]
       ())

(* Whom a job is for, wherever a message or a record says it. *)
let requester =
  "The DID of whoever the job is for: the principal whose `job:create` created \
   it, or, where a `rule` asked for it, whom that rule says it is for."

(* The member beside it. No `job:create` can state it. *)
let beside_requester =
  ( "rule",
    Author.schema ~ref_:(Author.ref v)
      ~description:
        "The rule that asked for the job. Absent where somebody asked for it."
      () )
