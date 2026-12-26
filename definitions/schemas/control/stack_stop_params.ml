open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "StackStopParams"
    (Author.schema ~title:"StackStopParams"
       ~description:
         "stack.stop's params: what xynolog stop takes, but its help."
       ~type_:[ Object ]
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
               ~description:
                 "The container runtime to ask, as --runtime names it. Absent: \
                  the one the stack's record names, else every installed one."
               () );
           ( "service",
             Author.schema
               ~description:"Just this one service, as --service names it."
               ~type_:[ String ] ~min_length:1 () );
           ( "group",
             Author.schema
               ~ref_:(Author.ref Service_group.v)
               ~description:
                 "Just this one group of services, as --group names it."
               () );
           ( "worker",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:
                 "Just this one worker, as --worker names it. Refused beside \
                  service or group, whose worker is every worker."
               () );
           ( "delete",
             Author.schema
               ~description:
                 "For a codespace target: destroy the codespace, state and \
                  all, and forget its record. The command line's --delete. \
                  Refused without deleteConfirmed."
               ~type_:[ Boolean ] () );
           ( "deleteConfirmed",
             Author.schema
               ~description:
                 "That the person confirmed the deletion: delete is refused \
                  with control.confirmation-required without it."
               ~type_:[ Boolean ] () );
           ( "dryRun",
             Author.schema
               ~description:
                 "Whether to stop nothing, and report each runtime command a \
                  stop would run as a command progress line."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
