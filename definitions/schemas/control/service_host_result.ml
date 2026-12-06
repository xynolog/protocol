open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceHostResult"
    (Author.schema ~title:"ServiceHostResult"
       ~description:
         "Where this machine and a run's instance meet, under a runtime: the \
          address the launcher publishes an instance's ports on, and the \
          address the instance reaches this machine's listeners at. A caller \
          writes it into a document before the run."
       ~type_:[ Object ]
       ~properties:
         [
           ("runtime", Author.schema ~ref_:(Author.ref Runtime.v) ());
           ( "address",
             Author.schema
               ~description:
                 "The host address: an IP address or a host name, as the \
                  launcher's own stack dials it under this runtime."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "runtime"; "address" ]
       ~additional_properties:(Boolean_schema false) ())
