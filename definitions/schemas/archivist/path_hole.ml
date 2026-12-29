open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "PathHole"
    (Author.schema
       ~description:
         "A part of a path that a table writes in braces, by its name, and \
          what fills it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema ~description:"Its name, as it is in the braces."
               ~type_:[ String ] ~pattern:"^[a-z][A-Za-z]*$" () );
           ( "what",
             Author.schema ~description:"What fills it, in prose."
               ~type_:[ String ] ~pattern:"\\S" () );
           ( "schema",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~description:"The schema of the text that fills it." () );
         ]
       ~required:[ "name"; "what"; "schema" ]
       ~additional_properties:(Boolean_schema false) ())
