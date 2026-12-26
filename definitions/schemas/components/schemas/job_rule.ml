open Xynolog_protocol_schema

let resource_text = "resource-text"

let v =
  Author.component "JobRule"
    (Author.schema
       ~description:
         "A rule by which the dispatcher asks for jobs itself, by its name in \
          definitions/tables/dispatcher/rules.ml. `resource-text`: every \
          resource has its text."
       ~type_:[ String ]
       ~enum:[ String_literal resource_text ]
       ())

(* Whom a job is for, wherever a message or a record says it. *)
let requester =
  "The DID of whoever the job is for: the principal whose `job:create` created \
   it, or, where a `rule` asked for it, the `creator` of the first event of \
   the resource's log."

(* The member beside it. No `job:create` can state it. *)
let beside_requester =
  ( "rule",
    Author.schema ~ref_:(Author.ref v)
      ~description:
        "The rule by which the dispatcher asked for the job itself. Absent \
         where somebody asked for it."
      () )
