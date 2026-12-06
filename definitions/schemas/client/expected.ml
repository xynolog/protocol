open Xynolog_protocol_schema

let v =
  Author.schema_file "client" "Expected"
    (Author.schema ~title:"Expected"
       ~description:
         "What a person believed they were signing in to: the did and the name \
          of the row they clicked, or of the entry they signed in to again."
       ~type_:[ Object ]
       ~properties:
         [
           ( "did",
             Author.schema ~description:"The did they believed it has."
               ~type_:[ String ] () );
           ( "name",
             Author.schema
               ~description:
                 "The name they believed it has. Absent when they had none."
               ~type_:[ String ] () );
         ]
       ~required:[ "did" ] ~additional_properties:(Boolean_schema false) ())
