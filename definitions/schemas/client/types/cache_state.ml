open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "CacheState"
    (Author.schema ~title:"CacheState"
       ~description:
         "Where a live query's key stands, told apart by `status`, \
          CacheStatus's (contract/CACHE-SEMANTICS.md): pending, with no value \
          yet; ready, with its value, a V; or failed, with the SDK's error. A \
          V is what the query holds, the cache's."
       ~one_of:
         [
           Author.schema ~description:"No value yet." ~type_:[ Object ]
             ~properties:
               [
                 ( "status",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "pending" ]
                     () );
               ]
             ~required:[ "status" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~description:"The key holds a value." ~type_:[ Object ]
             ~properties:
               [
                 ( "status",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "ready" ] () );
                 ( "value",
                   Author.schema ~description:"The value the key holds."
                     ~type_parameter:"V" () );
               ]
             ~required:[ "status"; "value" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema
             ~description:"The key holds no value, and its fetch failed."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "status",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "failed" ]
                     () );
                 ( "error",
                   Author.schema
                     ~description:"The failure: the SDK's own error."
                     ~sdk_error:() () );
               ]
             ~required:[ "status"; "error" ]
             ~additional_properties:(Boolean_schema false) ();
         ]
       ~discriminator:(Author.discriminator "status")
       ~type_parameters:[ "V" ] ())
