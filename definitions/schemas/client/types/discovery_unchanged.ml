open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DiscoveryUnchanged"
    (Author.schema ~title:"DiscoveryUnchanged"
       ~description:
         "Nothing changed since the last read of a launcher's discovery \
          document."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "unchanged" ]
               () );
         ]
       ~required:[ "kind" ] ~additional_properties:(Boolean_schema false) ())
