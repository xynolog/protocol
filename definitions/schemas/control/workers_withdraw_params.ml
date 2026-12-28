open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "WorkersWithdrawParams"
    (Author.schema ~title:"WorkersWithdrawParams"
       ~description:"workers.withdraw's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "name",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:"The worker to switch off." () );
           ("target", Author.schema ~ref_:(Author.ref Local_target.v) ());
         ]
       ~required:[ "apiVersion"; "name"; "target" ]
       ~additional_properties:(Boolean_schema false) ())
