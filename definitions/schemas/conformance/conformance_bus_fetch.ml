open Xynolog_protocol_schema

let v =
  Author.schema_file "conformance" "ConformanceBusFetch"
    (Author.schema ~title:"BusFetch"
       ~description:
         "A request on the bus a live case expects the client to make, on this \
          channel; `as` names its correlation id, for the backend to answer."
       ~type_:[ Object ]
       ~properties:
         [
           ( "fetch",
             Author.schema
               ~description:
                 "The request's channel, a request of \
                  definitions/tables/bus/registry.ml."
               ~type_:[ String ] ~pattern:"^[a-z]+:[a-z-]+$" () );
           ( "payload",
             Author.schema
               ~comment:
                 "A value the case expects, as a pattern \
                  (conformance/sdk/README.md, \"Values\"): JSON by nature. The \
                  request's payload."
               () );
           ( "as",
             Author.schema
               ~description:
                 "The request's correlation id, for the backend's answer."
               ~type_:[ String ] ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
         ]
       ~required:[ "fetch"; "as" ] ~additional_properties:(Boolean_schema false)
       ())
