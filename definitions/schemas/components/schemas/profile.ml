open Xynolog_protocol_schema

let v =
  Author.component "Profile"
    (Author.schema
       ~description:
         "What a principal last said it is called, and when: the profile a \
          `principal:profiled` event gives."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema ~description:"The name the principal last gave."
               ~type_:[ String ] () );
           ( "since",
             Author.schema
               ~description:"The timestamp of the event that gave it."
               ~type_:[ String ] () );
         ]
       ~required:[ "name"; "since" ]
       ~additional_properties:(Boolean_schema false) ())
