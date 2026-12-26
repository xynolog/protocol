open Xynolog_protocol_schema

(* What a job says in every state. *)
let in_state state =
  [
    ("status", Author.schema ~type_:[ String ] ~enum:[ String_literal state ] ());
    ("metadata", Author.schema ~ref_:(Author.ref Job_metadata.v) ());
    ("params", Author.schema ~ref_:(Author.ref Job_params.v) ());
  ]

let last_attempt =
  ( "lastAttempt",
    Author.schema
      ~ref_:(Author.ref Job_last_attempt.v)
      ~description:"Absent while nobody has taken the job before." () )

let v =
  Author.component "JobPending"
    (Author.schema ~description:"A job that waits for somebody to take it."
       ~type_:[ Object ]
       ~properties:(in_state "pending" @ [ last_attempt ])
       ~required:[ "status"; "metadata"; "params" ]
       ~additional_properties:(Boolean_schema false) ())
