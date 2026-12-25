open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "WorkersRemoveParams"
    (Author.schema ~title:"WorkersRemoveParams"
       ~description:"workers.remove's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "name",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:
                 "The worker to remove: one this machine's document states. \
                  One a knowledge base defines is switched off with \
                  workers.withdraw."
               () );
         ]
       ~required:[ "apiVersion"; "name" ]
       ~additional_properties:(Boolean_schema false) ())
