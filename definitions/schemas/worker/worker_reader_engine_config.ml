open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerReaderEngineConfig"
    (Author.schema
       ~description:
         "An engine a worker runs that reads files for their text, with the \
          programs its image carries. It has no model, and so no provider, \
          address or key (`contract/WORKER-SERVICE.md` § Giving a resource its \
          text)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "reads",
             Author.schema
               ~description:
                 "The types of file it reads. The worker claims, for each, the \
                  jobs that yield the anchored text of a file of that type, \
                  and with this engine no other job."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Derived_text_media_type.v) ())
               ~min_items:1 () );
         ]
       ~required:[ "reads" ] ~additional_properties:(Boolean_schema false) ())
