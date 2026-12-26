open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "WorkerPool"
    (Author.schema ~title:"WorkerPool"
       ~description:
         "The shared worker that does knowledge bases' jobs: its image, its \
          memory and its log level. They are shared, not any knowledge base's, \
          so its document is kept in the launcher's state home, in \
          `stack/workers.yaml`, not in a knowledge base's repository. A \
          knowledge base's jobs are done when its Inference document gives a \
          job an engine. A worker needs only the Gateway, and an account of \
          its own at each knowledge base's issuer."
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
             Author.schema ~description:"How the worker runs." ~type_:[ Object ]
               ~properties:
                 [
                   ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
                   ( "worker",
                     Author.schema ~description:"The Worker." ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                         ]
                       ~required:[ "image"; "resources" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:[ "logLevel"; "worker" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
