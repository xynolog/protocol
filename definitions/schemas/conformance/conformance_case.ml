open Xynolog_protocol_schema

let v =
  Author.schema_file "conformance" "ConformanceCase"
    (Author.schema
       ~description:
         "One case of the conformance corpus: a scenario every SDK's driver is \
          put through, a JSON file of conformance/sdk/wire, \
          conformance/sdk/live or conformance/worker/cases named by the case. \
          What the client is asked to do, what the backend does around it, and \
          the transcript a conforming client produces. \
          conformance/sdk/README.md explains each step; the compiler holds \
          every case of the corpus to this schema."
       ~type_:[ Object ]
       ~properties:
         [
           ( "about",
             Author.schema
               ~description:"What the case holds a client to, in a sentence."
               ~type_:[ String ] ~min_length:1 () );
           ( "source",
             Author.schema
               ~description:"Where the protocol or the spec states it."
               ~type_:[ String ] ~min_length:1 () );
           ( "planes",
             Author.schema
               ~description:
                 "The signal planes the case runs on. Absent, it runs on both."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Gateway_config.v
                         "/properties/signal/properties/type")
                    ())
               ~min_items:1 ~unique_items:true () );
           ( "tier",
             Author.schema
               ~description:
                 "A live case's tier: `fleet`, what every SDK with a live \
                  layer does, or `parity`, what one that implements all of \
                  CACHE-SEMANTICS does."
               ~type_:[ String ]
               ~enum:[ String_literal "fleet"; String_literal "parity" ]
               () );
           ( "telemetry",
             Author.schema
               ~description:
                 "Run the client exporting to an OTLP receiver, with an \
                  OpenTelemetry tracer installed. `recorded`: its sampler \
                  records every span, and once the client has exited what it \
                  exported is held to \
                  definitions/tables/sdk_telemetry/telemetry.ml; a worker case \
                  also holds the worker to a trace of its own for each job it \
                  ran (conformance/worker/README.md). `dropped`: its sampler \
                  drops every span (OTEL_TRACES_SAMPLER `always_off`), and \
                  once the client has exited it has exported the table's \
                  metrics and no span. Absent, the client runs with no tracer \
                  installed and exports nothing."
               ~type_:[ String ]
               ~enum:[ String_literal "recorded"; String_literal "dropped" ]
               () );
           ( "steps",
             Author.schema ~description:"The steps, run in order."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Conformance_step.v) ())
               ~min_items:1 () );
         ]
       ~required:[ "about"; "source"; "steps" ]
       ~additional_properties:(Boolean_schema false) ())
