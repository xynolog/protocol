open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "WorkersAddParams"
    (Author.schema ~title:"WorkersAddParams"
       ~description:
         "workers.add's params: a worker's name, and the models it is given. \
          The launcher writes both into this machine's WorkerPool document, \
          where a person can change them."
       ~type_:[ Object ]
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
                 "What the new worker is called. A name that a worker of this \
                  machine has, or one a knowledge base here defines, is \
                  refused."
               () );
           ( "inference",
             Author.schema
               ~ref_:(Author.ref_at Roots_init_params.v "/properties/inference")
               ~description:"The provider of its models." () );
           ( "model",
             Author.schema
               ~description:
                 "The model it does each job with. Absent: the one roots.init \
                  binds for the provider."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "apiVersion"; "name"; "inference" ]
       ~additional_properties:(Boolean_schema false) ())
