open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceRunResult"
    (Author.schema ~title:"ServiceRunResult"
       ~description:
         "A run that ended: its instance exited. Sent once the instance's \
          container has exited, after all of its output."
       ~type_:[ Object ]
       ~properties:
         [
           ("instance", Author.schema ~ref_:(Author.ref Run_instance.v) ());
           ( "exitCode",
             Author.schema
               ~description:
                 "The instance's exit status: the service's own, since nothing \
                  supervises it (R1). An instance a signal ended exits with \
                  128 and the signal's number: 143 for SIGTERM, 137 for \
                  SIGKILL."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "ranMs",
             Author.schema
               ~description:
                 "Milliseconds from its container's start to its exit."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "instance"; "exitCode"; "ranMs" ]
       ~additional_properties:(Boolean_schema false) ())
