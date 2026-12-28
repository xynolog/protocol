open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "WorkersListResult"
    (Author.schema ~title:"WorkersListResult"
       ~description:
         "The workers this machine can run: those its WorkerPool document \
          states, and those the knowledge bases registered here define."
       ~type_:[ Object ]
       ~properties:
         [
           ( "workers",
             Author.schema
               ~description:
                 "Each worker once: local first, then the others by name."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Machine_worker.v) ())
               () );
         ]
       ~required:[ "workers" ] ~additional_properties:(Boolean_schema false) ())
