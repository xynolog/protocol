open Xynolog_protocol_schema

let named = Author.component "ToolArgument"

(* A reference is of a schema's name alone, so this one can be to itself. *)
let itself = Author.ref (named (Author.schema ()))

(* A member's name, where a name a credential goes by is refused. *)
let member_name =
  Author.schema
    ~not_:
      (Author.schema
         ~enum:
           (List.map
              (fun name -> Schema.String_literal name)
              Instrument.credential_names)
         ())
    ()

let v =
  named
    (Author.schema
       ~description:
         "A value within a tool call's arguments: any JSON, with no member, at \
          any depth, under a name a credential goes by."
       ~type_:[ Object; Array; String; Number; Boolean; Null ]
       ~property_names:member_name
       ~additional_properties:(Author.schema ~ref_:itself ())
       ~items:(Author.schema ~ref_:itself ())
       ())
