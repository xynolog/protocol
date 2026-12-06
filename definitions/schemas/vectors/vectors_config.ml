open Xynolog_protocol_schema

let v =
  Author.schema_file "vectors" "VectorsConfig"
    (Author.schema
       ~description:
         "The vector index a service writes or searches, and what that kind of \
          index needs to be reached: one of the kinds `xynolog-vectors` has a \
          store for, told apart by `type`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Qdrant_vectors_config.v) ();
           Author.schema ~ref_:(Author.ref Memory_vectors_config.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("qdrant", Qdrant_vectors_config.v);
                ("memory", Memory_vectors_config.v);
              ]
            "type")
       ())
