open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "FieldFault"
    (Author.schema ~title:"FieldFault"
       ~description:"One fault in a request's params, named where it is."
       ~type_:[ Object ]
       ~properties:
         [
           ( "field",
             Author.schema
               ~description:
                 "Where in the params the fault is, as a JSON pointer (RFC \
                  6901); empty for the params as a whole."
               ~type_:[ String ] () );
           ( "message",
             Author.schema ~description:"What is wrong there." ~type_:[ String ]
               () );
         ]
       ~required:[ "field"; "message" ]
       ~additional_properties:(Boolean_schema false) ())
