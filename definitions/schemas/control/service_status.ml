open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceStatus"
    (Author.schema ~title:"ServiceStatus"
       ~description:
         "One service, as xynolog status reads it: where it runs, its state, \
          and whether it answers. Nothing is reported that the launcher did \
          not observe: an endpoint is named only when the stack's record or \
          the descriptor names one, and a page to open only when the service \
          answers."
       ~type_:[ Object ]
       ~properties:
         [
           ( "role",
             Author.schema
               ~ref_:(Author.ref Service_role.v)
               ~description:"The service, as xynolog status names it." () );
           ( "worker",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:
                 "For the role worker: which of the machine's workers, each of \
                  which is a service of its own here."
               () );
           ( "group",
             Author.schema
               ~ref_:(Author.ref Service_group.v)
               ~description:
                 "The group it belongs to: its role's, as \
                  definitions/tables/control/service_groups.ml states it."
               () );
           ( "product",
             Author.schema
               ~description:
                 "The product its driver names (Neo4j, Keycloak), when its \
                  record names a driver."
               ~type_:[ String ] () );
           ( "runsOn",
             Author.schema
               ~description:
                 "Where it runs: the runtime its container runs under, \
                  external (somebody else runs it), or host (a process on this \
                  machine). Absent when nothing runs it."
               ~type_:[ String ] () );
           ( "state",
             Author.schema
               ~description:
                 "running: its container runs. stopped: its container exists \
                  and does not run (containerState says how). reachable, \
                  unreachable: somebody else runs it, and its endpoint answers \
                  or does not. absent: there is no container of it. \
                  not-configured: the stack's documents ask for none. unknown: \
                  the runtime that would run it did not answer, so nothing of \
                  it was inspected."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "running";
                   String_literal "stopped";
                   String_literal "reachable";
                   String_literal "unreachable";
                   String_literal "absent";
                   String_literal "not-configured";
                   String_literal "unknown";
                 ]
               () );
           ( "containerState",
             Author.schema
               ~description:
                 "The runtime's own word for a container that is not running \
                  (exited, created)."
               ~type_:[ String ] () );
           ( "container",
             Author.schema
               ~ref_:(Author.ref Service_container.v)
               ~description:
                 "The container it runs in, when state is running or stopped \
                  and the launcher recorded all of this when it started it. \
                  Absent where there is no container to describe: somebody \
                  else runs the service, a process on this machine does, its \
                  container is gone or was never asked for, or the runtime did \
                  not answer."
               () );
           ( "healthy",
             Author.schema ~description:"Whether its health endpoint answers."
               ~type_:[ Boolean ] () );
           ( "counted",
             Author.schema
               ~description:
                 "Whether its health counts toward its knowledge base's: a \
                  service the documents ask for none of, and a telemetry \
                  backend --no-observe leaves out, do not."
               ~type_:[ Boolean ] () );
           ( "probe",
             Author.schema
               ~description:
                 "The endpoint the launcher asks its health of: an http URL, \
                  or tcp://host:port."
               ~type_:[ String ] () );
           ( "page",
             Author.schema
               ~description:
                 "The page a person opens: the Browser, the interfaces of \
                  Neo4j, Qdrant, Jaeger and Prometheus, the collector's \
                  metrics readout. Present only when the service answers. The \
                  collector's OTLP receiver is never one. It carries no \
                  secret: a page that asks for a password or a key asks the \
                  person."
               ~type_:[ String ] () );
           ( "realm",
             Author.schema
               ~description:
                 "For the issuer the knowledge base signs in at, when it is \
                  the machine's: its realm there."
               ~type_:[ String ] () );
           ( "serves",
             Author.schema
               ~description:
                 "For a service several knowledge bases share: the name of \
                  each it serves, as knowledgeBases names them."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "role"; "group"; "state"; "healthy"; "counted" ]
       ~additional_properties:(Boolean_schema false) ())
