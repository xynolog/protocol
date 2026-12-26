open Xynolog_protocol_schema

let v =
  Author.schema_file "conformance" "ConformanceHttpFetch"
    (Author.schema ~title:"HttpFetch"
       ~description:
         "A read over HTTP a live case expects the client to make: an \
          operation of the gateway's API by its method and path, with the \
          values its path and its query carry. The stand-in Archivist answers \
          it from what the case seeded."
       ~type_:[ Object ]
       ~properties:
         [
           ( "fetch",
             Author.schema ~description:"The operation, by its method and path."
               ~type_:[ String ] ~pattern:"^GET /" () );
           ( "params",
             Author.schema
               ~comment:
                 "A value the case expects, as a pattern \
                  (conformance/sdk/README.md, \"Values\"): JSON by nature. The \
                  values its path and its query carried."
               () );
           ( "status",
             Author.schema
               ~description:
                 "The status it was answered: 200 where the case does not say."
               ~type_:[ Integer ] ~minimum:100. ~maximum:599. () );
         ]
       ~required:[ "fetch" ] ~additional_properties:(Boolean_schema false) ())
