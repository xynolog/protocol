open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceOutput"
    (Author.schema ~title:"ServiceOutput"
       ~description:
         "notifications/serviceOutput: one line a run's instance wrote, from \
          its start, every line, in the order of its stream, as the instance \
          wrote it. The launcher gives an instance none of its own secrets \
          (R2), and keeps no copy."
       ~type_:[ Object ]
       ~properties:
         [
           ("requestId", Author.schema ~ref_:(Author.ref Request_id.v) ());
           ("instance", Author.schema ~ref_:(Author.ref Run_instance.v) ());
           ("stream", Author.schema ~ref_:(Author.ref Output_stream.v) ());
           ( "line",
             Author.schema ~description:"The line, without its newline."
               ~type_:[ String ] () );
         ]
       ~required:[ "requestId"; "instance"; "stream"; "line" ]
       ~additional_properties:(Boolean_schema false) ())
