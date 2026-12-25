open Xynolog_protocol_schema

let v =
  Author.component "Profile"
    (Author.schema
       ~description:
         "What a principal is called, and since when: the profile its latest \
          `principal:profiled` event gives."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema ~description:"The name its issuer last gave it."
               ~type_:[ String ] () );
           ( "since",
             Author.schema
               ~description:"The timestamp of the event that gave it."
               ~type_:[ String ] () );
         ]
       ~required:[ "name"; "since" ]
       ~additional_properties:(Boolean_schema false) ())
