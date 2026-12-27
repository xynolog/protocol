open Xynolog_protocol_schema

let v =
  Author.component "BrowseProfilesResult"
    (Author.schema
       ~description:
         "The principals asked after, or everybody, each with the name the \
          knowledge base knows them by. One it knows no name of is absent."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "profiles",
                     Author.schema
                       ~description:
                         "Each a person or a program, in the order of their \
                          DIDs' bytes."
                       ~type_:[ Array ]
                       ~items:(Author.schema ~ref_:(Author.ref Agent.v) ())
                       () );
                 ]
               ~required:[ "profiles" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "response" ] ())
