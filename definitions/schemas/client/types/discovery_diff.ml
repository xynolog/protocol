open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DiscoveryDiff"
    (Author.schema ~title:"DiscoveryDiff"
       ~description:
         "How one poll's knowledge bases changed since the last state it gave."
       ~type_:[ Object ]
       ~properties:
         [
           ( "state",
             Author.schema
               ~ref_:(Author.ref Discovery_state.v)
               ~description:"The state the poll found." () );
           ( "added",
             Author.schema
               ~description:"Each knowledge base the last state did not have."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Discovered_kb.v) ())
               () );
           ( "updated",
             Author.schema
               ~description:
                 "Each knowledge base the last state had at the same address, \
                  now otherwise."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Discovered_kb.v) ())
               () );
           ( "removed",
             Author.schema
               ~description:
                 "Each knowledge base the last state had, and this one does \
                  not."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Discovered_kb.v) ())
               () );
           ( "duplicated",
             Author.schema
               ~description:
                 "Each address, as host:port, that more than one of the \
                  state's knowledge bases is at. At most one of them is true: \
                  `added` and `removed` count each address once, and every one \
                  is in `state`."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~min_length:1 ())
               () );
         ]
       ~required:[ "state"; "added"; "updated"; "removed"; "duplicated" ]
       ~additional_properties:(Boolean_schema false) ())
