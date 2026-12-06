open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceSignalParams"
    (Author.schema ~title:"ServiceSignalParams"
       ~description:"service.signal's params: a signal for a run's instance."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "target",
             Author.schema
               ~ref_:(Author.ref Local_target.v)
               ~description:
                 "The knowledge base whose stack documents name the service's \
                  image, and whose stack the instance belongs to: stack.stop \
                  of it removes the instance too."
               () );
           ( "runtime",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:
                 "The container runtime to ask, as --runtime names it. Absent: \
                  the one the stack's record names, else the first installed \
                  one."
               () );
           ("instance", Author.schema ~ref_:(Author.ref Run_instance.v) ());
           ( "signal",
             Author.schema
               ~description:
                 "term: SIGTERM, and SIGKILL 15 seconds later if it has not \
                  exited. kill: SIGKILL, so nothing it would settle on the way \
                  out is settled."
               ~type_:[ String ]
               ~enum:[ String_literal "term"; String_literal "kill" ]
               () );
         ]
       ~required:[ "apiVersion"; "target"; "instance"; "signal" ]
       ~additional_properties:(Boolean_schema false) ())
