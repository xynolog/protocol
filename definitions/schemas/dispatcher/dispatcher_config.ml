open Xynolog_protocol_schema

let v =
  Author.schema_file "dispatcher" "DispatcherConfig"
    (Author.schema
       ~description:
         "Everything the dispatcher reads at boot: nothing in it is defaulted \
          by the dispatcher. The launcher writes it for the dispatcher it \
          starts, from the knowledge base's stack documents, and the \
          dispatcher reads it from the path its `--config` flag names (its \
          image passes `/etc/xynolog/dispatcher.json`). Started without \
          `--config`, or with a path that names no file, the dispatcher \
          refuses to start and says which. Secrets are never values here: a \
          field that needs one names the environment variable holding it. The \
          dispatcher's other inputs are the environment variables \
          definitions/tables/service_environment/variables.ml lists for it, \
          and the ones this document names. A document that is not this \
          schema's is refused at boot, by its first fault \
          (definitions/tables/service_environment/boot_refusals.ml's \
          `invalid`)."
       ~type_:[ Object ]
       ~properties:
         [
           ("kb", Author.schema ~ref_:(Author.ref Kb_identity.v) ());
           ( "gatewayUrl",
             Author.schema
               ~description:
                 "The URL the dispatcher reaches the gateway at: its only \
                  route to the bus."
               ~type_:[ String ] ~min_length:1 () );
           ( "identity",
             Author.schema
               ~ref_:(Author.ref Service_identity.v)
               ~description:
                 "The issuer the dispatcher's service account signs in at."
               () );
           ( "queue",
             Author.schema
               ~description:
                 "The JetStream broker holding the job queue, whose layout is \
                  definitions/tables/jobs/storage.ml."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "servers",
                     Author.schema
                       ~description:
                         "The broker's address (`host:port`, or several, \
                          comma-separated)."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "userEnv",
                     Author.schema
                       ~description:
                         "The environment variable holding the broker user, \
                          when the broker requires one."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "passwordEnv",
                     Author.schema
                       ~description:
                         "The environment variable holding the broker \
                          password, when the broker requires one."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "servers" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "port",
             Author.schema
               ~description:"The port the dispatcher answers `/health` on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
           ( "timing",
             Author.schema
               ~description:
                 "The queue's clocks, in milliseconds. The launcher writes the \
                  values a deployment runs with; a test harness shrinks them."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tickMs",
                     Author.schema
                       ~description:
                         "How often the queue wakes workers again for its \
                          pending jobs and sweeps for dead workers, and how \
                          soon the dispatcher looks again at a resource it \
                          could not read. Waking workers again is insurance \
                          against a lost wake-up, not dispatch."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "staleRunningMs",
                     Author.schema
                       ~description:
                         "How long a running job may go without progress, a \
                          checkpoint or a claim before its worker is presumed \
                          dead."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "ackWaitMs",
                     Author.schema
                       ~description:
                         "How long the broker waits, after this dispatcher \
                          stops renewing a job's lease, before redelivering \
                          its message."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "retentionMs",
                     Author.schema
                       ~description:
                         "How long the queue keeps a job once it has ended, \
                          and a job record that does not decode after its last \
                          write. Past it no list and no status gives the job."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "retentionSweepMs",
                     Author.schema
                       ~description:
                         "How often the jobs and records past `retentionMs` \
                          are announced as let go of, and deleted, and how \
                          often the dispatcher looks at every resource."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "progressWriteIntervalMs",
                     Author.schema
                       ~description:
                         "The least time between two progress writes for one \
                          job. A report that comes sooner waits, in place of \
                          any that waits already, and is written when this has \
                          passed."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "bootDeadlineMs",
                     Author.schema
                       ~description:
                         "How long the dispatcher waits at boot for the broker \
                          before it exits, so that a restart policy can retry."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:
                 [
                   "tickMs";
                   "staleRunningMs";
                   "ackWaitMs";
                   "retentionMs";
                   "retentionSweepMs";
                   "progressWriteIntervalMs";
                   "bootDeadlineMs";
                 ]
               ~additional_properties:(Boolean_schema false) () );
           ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
           ("logFormat", Author.schema ~ref_:(Author.ref Log_format.v) ());
         ]
       ~required:
         [
           "kb";
           "gatewayUrl";
           "identity";
           "queue";
           "port";
           "timing";
           "logLevel";
           "logFormat";
         ]
       ~additional_properties:(Boolean_schema false) ())
