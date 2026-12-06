open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "EnginesWithLimits"
    (Author.schema ~title:"EnginesWithLimits"
       ~description:
         "The knowledge base's engines, in the order `browse:engines-result` \
          names them, each with the limits reported for it."
       ~type_:[ Array ]
       ~items:(Author.schema ~ref_:(Author.ref Engine_with_limits.v) ())
       ())
