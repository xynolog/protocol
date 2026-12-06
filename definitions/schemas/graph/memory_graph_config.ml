open Xynolog_protocol_schema

let v =
  Author.schema_file "graph" "MemoryGraphConfig"
    (Author.schema
       ~description:
         "A graph held in the memory of the one process that is given it: for \
          a test. It cannot be shared between processes, so a service that \
          writes the graph for another to read, or reads what another wrote, \
          refuses it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "memory" ]
               () );
         ]
       ~required:[ "type" ] ~additional_properties:(Boolean_schema false) ())
