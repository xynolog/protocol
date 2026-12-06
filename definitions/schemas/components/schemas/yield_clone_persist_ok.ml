open Xynolog_protocol_schema

let v =
  Author.component "YieldClonePersistOk"
    (Author.schema
       ~description:
         "Success reply after cloning a resource, matched to the originating \
          command by correlationId."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema
               ~ref_:(Author.ref Yielded_resource.v)
               ~description:
                 "The clone's identity — a new resource, distinct from its \
                  parent."
               () );
         ]
       ~required:[ "response" ] ())
