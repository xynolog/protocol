open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "StatusSnapshotParams"
    (Author.schema ~title:"StatusSnapshotParams"
       ~description:"status.snapshot's params." ~type_:[ Object ]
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
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
