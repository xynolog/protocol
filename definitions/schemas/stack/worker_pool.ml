open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "WorkerPool"
    (Author.schema ~title:"WorkerPool"
       ~description:
         "The workers that do knowledge bases' jobs on one machine: how each \
          runs, and those the machine itself provides. They are shared, not \
          any knowledge base's, so their document is kept in the launcher's \
          state home, in `stack/workers.yaml`, not in a knowledge base's \
          repository. A knowledge base's Inference documents define the \
          others: `local`, which does its jobs with the one its stack starts \
          on, and one for each other document that gives a job an engine and \
          whose name a worker can have, called by that name. Each worker is a \
          process and an account of its own, and serves the knowledge bases it \
          is switched on for. A worker needs only the Gateway, and an account \
          of its own at each knowledge base's issuer."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Stack_api_version.v) () );
           ( "kind",
             Author.schema ~type_:[ String ]
               ~const:(String_literal "WorkerPool") () );
           ("metadata", Author.schema ~ref_:(Author.ref Metadata.v) ());
           ( "spec",
             Author.schema
               ~description:
                 "How each worker runs, and the workers this machine provides."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
                   ( "worker",
                     Author.schema
                       ~description:
                         "What each worker of this machine runs, whoever \
                          defines it."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                         ]
                       ~required:[ "image"; "resources" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "workers",
                     Author.schema
                       ~description:
                         "The workers this machine provides, each with models \
                          of its own, the same at every knowledge base. \
                          Absent: there are only those the knowledge bases \
                          define. The launcher refuses a name stated twice \
                          here or defined by a knowledge base on this machine, \
                          an engine whose provider the worker states none of, \
                          and a worker with no engine."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~description:"A worker."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "name",
                                  Author.schema ~ref_:(Author.ref Worker_name.v)
                                    ~description:
                                      "What it is called. `local` is each \
                                       knowledge base's own."
                                    ~not_:
                                      (Author.schema
                                         ~const:(String_literal "local") ())
                                    () );
                                ( "providers",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Inference.v
                                         "/properties/spec/properties/providers")
                                    () );
                                ( "jobs",
                                  Author.schema ~ref_:(Author.ref Job_engines.v)
                                    () );
                              ]
                            ~required:[ "name"; "providers"; "jobs" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                 ]
               ~required:[ "logLevel"; "worker" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
