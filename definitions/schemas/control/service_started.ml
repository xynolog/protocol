open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceStarted"
    (Author.schema ~title:"ServiceStarted"
       ~description:
         "notifications/serviceStarted: a run's instance is running. Sent \
          once, before any of its output."
       ~type_:[ Object ]
       ~properties:
         [
           ("requestId", Author.schema ~ref_:(Author.ref Request_id.v) ());
           ("instance", Author.schema ~ref_:(Author.ref Run_instance.v) ());
           ( "container",
             Author.schema
               ~description:"The runtime's name for the instance's container."
               ~type_:[ String ] ~min_length:1 () );
           ( "documentPath",
             Author.schema
               ~description:
                 "Where the instance reads its document: the path the image's \
                  own arguments name. Present when the run gave a document."
               ~type_:[ String ] ~pattern:"^/" () );
           ( "address",
             Author.schema
               ~description:
                 "The host address the instance's ports are published on, as \
                  service.host names it for the run's runtime."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "requestId"; "instance"; "container"; "address" ]
       ~additional_properties:(Boolean_schema false) ())
