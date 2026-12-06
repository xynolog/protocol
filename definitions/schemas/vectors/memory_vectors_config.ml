open Xynolog_protocol_schema

let v =
  Author.schema_file "vectors" "MemoryVectorsConfig"
    (Author.schema
       ~description:
         "A vector index held in the memory of the one process that is given \
          it: for a test. It cannot be shared between processes, so a service \
          that writes the index for another to search, or searches what \
          another wrote, refuses it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "memory" ]
               () );
         ]
       ~required:[ "type" ] ~additional_properties:(Boolean_schema false) ())
