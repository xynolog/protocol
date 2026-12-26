open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "LogsFollowParams"
    (Author.schema ~title:"LogsFollowParams"
       ~description:"logs.follow's params." ~type_:[ Object ]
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
           ( "service",
             Author.schema
               ~description:
                 "Just this service's container, as --service names it. \
                  Absent: each Xynolog service the stack runs."
               ~type_:[ String ] ~min_length:1 () );
           ( "worker",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:
                 "Just this one worker, as --worker names it. Refused beside \
                  service, whose worker is every worker."
               () );
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
