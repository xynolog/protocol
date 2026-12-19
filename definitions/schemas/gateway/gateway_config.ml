open Xynolog_protocol_schema

let v =
  Author.schema_file "gateway" "GatewayConfig"
    (Author.schema
       ~description:
         "Everything the gateway reads at boot: nothing in it is defaulted by \
          the gateway. The launcher writes it for the gateway it starts — from \
          the knowledge base's committed identity and its stack documents — \
          and a gateway started any other way is given the same document at \
          the path its `--config` flag names (the image passes \
          `/etc/xynolog/gateway.json`). Started without `--config`, or with a \
          path that names no file, the gateway refuses to start and says \
          which. Secrets are never values here: a field that needs one names \
          the environment variable holding it. The gateway's other inputs are \
          the environment variables \
          definitions/tables/service_environment/variables.ml lists for it, \
          and the ones this document names. A document that is not this \
          schema's is refused at boot, by its first fault \
          (definitions/tables/service_environment/boot_refusals.ml's \
          `invalid`)."
       ~type_:[ Object ]
       ~properties:
         [
           ("kb", Author.schema ~ref_:(Author.ref Kb_identity.v) ());
           ( "port",
             Author.schema
               ~description:
                 "The port the gateway listens on, on every address the host \
                  has: IPv4 and IPv6."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
           ( "publicUrl",
             Author.schema
               ~description:
                 "The URL clients reach this gateway at: the `servers` entry \
                  of the OpenAPI document it serves."
               ~type_:[ String ] ~min_length:1 () );
           ( "identity",
             Author.schema ~description:"The issuer this knowledge base trusts."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "issuer",
                     Author.schema
                       ~description:
                         "The issuer URL, exactly as tokens carry it in `iss`."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "subjectClaim",
                     Author.schema
                       ~description:
                         "The claim a person's DID is built from: \
                          `did:web:<domain>:users:<its value>`."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "issuer"; "subjectClaim" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "archivist",
             Author.schema
               ~ref_:(Author.ref Service_address.v)
               ~description:"Where the Archivist listens." () );
           ( "signal",
             Author.schema
               ~description:
                 "The signal plane: `in-process`, one gateway on its own \
                  fabric; or `nats`, the fabric every replica on one broker \
                  shares, which requires `servers` and a broker with \
                  JetStream."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "type",
                     Author.schema ~type_:[ String ]
                       ~enum:
                         [ String_literal "in-process"; String_literal "nats" ]
                       () );
                   ( "servers",
                     Author.schema
                       ~description:
                         "The broker's address (`host:port`, or several, \
                          comma-separated). Required for `nats`."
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
               ~required:[ "type" ]
               ~additional_properties:(Boolean_schema false) () );
           ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
           ("logFormat", Author.schema ~ref_:(Author.ref Log_format.v) ());
           ( "capacity",
             Author.schema
               ~description:
                 "What this gateway process can hold, from the memory its \
                  deployment gives it. `queuedBytes`: the bytes queued for all \
                  its streams together; at it, a new stream is refused with \
                  503 (`AtCapacity`, code `capacity`) until the queues drain — \
                  each stream's own bound is \
                  `x-xynolog-limits.pendingWriteBytes`. `connections`: the \
                  connections it holds open at once; one past it is closed \
                  unanswered. The launcher derives both from the memory it \
                  gives the gateway's container."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "queuedBytes",
                     Author.schema ~type_:[ Integer ] ~minimum:1.
                       ~maximum:9007199254740991. () );
                   ( "connections",
                     Author.schema ~type_:[ Integer ] ~minimum:1.
                       ~maximum:9007199254740991. () );
                 ]
               ~required:[ "queuedBytes"; "connections" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:
         [
           "kb";
           "port";
           "publicUrl";
           "identity";
           "archivist";
           "signal";
           "logLevel";
           "logFormat";
           "capacity";
         ]
       ~additional_properties:(Boolean_schema false) ())
