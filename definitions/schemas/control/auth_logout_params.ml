open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "AuthLogoutParams"
    (Author.schema ~title:"AuthLogoutParams"
       ~description:"auth.logout's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "target",
             Author.schema ~ref_:(Author.ref Target.v)
               ~description:
                 "Which knowledge base's stack. Absent: the one the command \
                  line chooses, standing where the control server was started."
               () );
           ( "runtime",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:"Keep to the local stacks, as --runtime does." () );
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
