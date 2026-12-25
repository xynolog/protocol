open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "LogRecord"
    (Author.schema ~title:"LogRecord"
       ~description:
         "One line one of a stack's services wrote. The launcher removes from \
          it each secret value the launcher generated or read; anything else \
          the service wrote is the client's to handle. The launcher keeps no \
          copy."
       ~type_:[ Object ]
       ~properties:
         [
           ("requestId", Author.schema ~ref_:(Author.ref Request_id.v) ());
           ( "service",
             Author.schema
               ~ref_:(Author.ref Service_role.v)
               ~description:"The role whose container wrote the line." () );
           ( "worker",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:
                 "For the role worker: which of the machine's workers wrote \
                  the line."
               () );
           ( "stream",
             Author.schema
               ~ref_:(Author.ref Output_stream.v)
               ~description:"Which of the container's streams the line was on."
               () );
           ( "line",
             Author.schema ~description:"The line, without its newline."
               ~type_:[ String ] () );
           ( "receivedAt",
             Author.schema
               ~description:
                 "When the launcher read the line, in RFC 3339 with its \
                  fraction: a container's own lines carry the time it wrote \
                  them, if any."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "requestId"; "service"; "stream"; "line"; "receivedAt" ]
       ~additional_properties:(Boolean_schema false) ())
