open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "WorkersGiveParams"
    (Author.schema ~title:"WorkersGiveParams"
       ~description:"workers.give's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "name",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:"The worker to switch on." () );
           ("target", Author.schema ~ref_:(Author.ref Local_target.v) ());
         ]
       ~required:[ "apiVersion"; "name"; "target" ]
       ~additional_properties:(Boolean_schema false) ())
