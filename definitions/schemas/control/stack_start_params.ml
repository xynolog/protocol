open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "StackStartParams"
    (Author.schema ~title:"StackStartParams"
       ~description:
         "stack.start's params: what xynolog start takes, but its help and its \
          narration switches."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "target",
             Author.schema ~ref_:(Author.ref Target.v)
               ~description:
                 "Which knowledge base's stack. Absent: the one the command \
                  line chooses, standing where the control server was started."
               () );
           ( "runtime",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:
                 "The container runtime to ask, as --runtime names it; a start \
                  that succeeds saves it as the machine's choice. Absent: the \
                  one the stack's record names, else runtimes.status's chosen."
               () );
           ( "config",
             Author.schema
               ~description:
                 "The Inference document to run, as --config names it. Absent: \
                  the knowledge base's recorded preference, else the default."
               ~type_:[ String ] ~min_length:1 () );
           ( "service",
             Author.schema
               ~description:"Just this one service, as --service names it."
               ~type_:[ String ] ~min_length:1 () );
           ( "group",
             Author.schema
               ~ref_:(Author.ref Service_group.v)
               ~description:
                 "Just this one group of services, as --group names it."
               () );
           ( "worker",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:
                 "Just this one worker, as --worker names it. Refused beside \
                  service or group, whose worker is every worker."
               () );
           ( "codespaceName",
             Author.schema
               ~description:
                 "For a codespace target: which of the repository's \
                  codespaces, as --codespace names it."
               ~type_:[ String ] ~min_length:1 () );
           ( "machine",
             Author.schema
               ~description:
                 "For a codespace target being created: its VM class, as \
                  --machine names it."
               ~type_:[ String ] ~min_length:1 () );
           ( "idleTimeout",
             Author.schema
               ~description:
                 "For a codespace target being created: inactivity before it \
                  stops, as --idle-timeout takes it."
               ~type_:[ String ] ~min_length:1 () );
           ( "retentionPeriod",
             Author.schema
               ~description:
                 "For a codespace target being created: how long a stopped \
                  codespace is kept, as --retention-period takes it."
               ~type_:[ String ] ~min_length:1 () );
           ( "observe",
             Author.schema
               ~description:
                 "Whether to start the telemetry backends, Jaeger and \
                  Prometheus. false is --no-observe. Absent: true."
               ~type_:[ Boolean ] () );
           ( "ollamaCache",
             Author.schema
               ~description:
                 "Where a started Ollama keeps its models, as --ollama-cache \
                  names it. Absent: the host's ~/.ollama when there is one, \
                  else the named volume — what the command line's prompt does \
                  when nobody answers it."
               ~type_:[ String ]
               ~enum:[ String_literal "host"; String_literal "volume" ]
               () );
           ( "dryRun",
             Author.schema
               ~description:
                 "Whether to run nothing, and report each runtime command a \
                  start would run as a command progress line."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
