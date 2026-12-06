open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceHostParams"
    (Author.schema ~title:"ServiceHostParams"
       ~description:"service.host's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "runtime",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:
                 "The container runtime to ask, as --runtime names it. Absent: \
                  the one the stack's record names, else the first installed \
                  one."
               () );
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
