open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DiscoveryManaged"
    (Author.schema ~title:"DiscoveryManaged"
       ~description:
         "The knowledge bases a launcher manages: none is a launcher that \
          manages nothing."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "managed" ]
               () );
           ( "kbs",
             Author.schema
               ~description:"Each knowledge base, as the document lists it."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Discovered_kb.v) ())
               () );
         ]
       ~required:[ "kind"; "kbs" ] ~additional_properties:(Boolean_schema false)
       ())
