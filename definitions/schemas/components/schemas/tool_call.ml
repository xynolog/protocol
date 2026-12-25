open Xynolog_protocol_schema

(* A call's own members, wherever a call is. *)
let call_id = ("callId", Author.schema ~ref_:(Author.ref Call_id.v) ())

let tool =
  ( "tool",
    Author.schema ~description:"The tool's name, as the model was given it."
      ~type_:[ String ] ~min_length:1 () )

let arguments =
  ("arguments", Author.schema ~ref_:(Author.ref Tool_arguments.v) ())

let v =
  Author.component "ToolCall"
    (Author.schema
       ~description:"A model's call of a tool: which tool, and with what."
       ~type_:[ Object ]
       ~properties:[ call_id; tool; arguments ]
       ~required:[ "callId"; "tool"; "arguments" ]
       ~additional_properties:(Boolean_schema false) ())
