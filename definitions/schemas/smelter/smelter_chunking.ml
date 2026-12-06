open Xynolog_protocol_schema

let v =
  Author.schema_file "smelter" "SmelterChunking"
    (Author.schema
       ~description:
         "The two numbers a text is cut by before it is embedded, both in \
          tokens, a token being taken as four code points."
       ~type_:[ Object ]
       ~properties:
         [
           ( "chunkSize",
             Author.schema ~description:"The size of a chunk."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "overlap",
             Author.schema
               ~description:"How much of a chunk the next one repeats."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "chunkSize"; "overlap" ]
       ~additional_properties:(Boolean_schema false) ())
