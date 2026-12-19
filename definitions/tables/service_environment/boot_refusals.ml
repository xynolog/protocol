open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Service_environment_boot_refusals

let v =
  Author.table "service-environment" "boot-refusals" ~stamp
    {
      comment =
        "What a service that reads a configuration document writes when it \
         will not start on that document or on its environment: `line`, once, \
         to stderr, with the refusal in place of `{refusal}`, and then it \
         exits with `exitCode` without ever serving. `services` is each \
         service that refuses so; each refusal is one of `refusals`, word for \
         word, with each `{name}` filled as the row's `situation` says and \
         nothing else varying. `{service}` is the service's name, as \
         `services` writes it, and `{schema}` its document's schema: \
         `GatewayConfig`, `ArchivistConfig`, `DispatcherConfig` or \
         `SmelterConfig`. A Worker service, a Librarian and a Weaver refuse in \
         `line` too, and exit with `exitCode`, in the words of their own \
         tables' `boot` (definitions/tables/worker/messages.ml, \
         definitions/tables/librarian/messages.ml, \
         definitions/tables/weaver/messages.ml), a row of which may be one of \
         `refusals`, with `{service}` `worker`, `librarian` or `weaver` and \
         `{schema}` `WorkerConfig`, `LibrarianConfig` or `WeaverConfig`. Some \
         refusals of the Smelter and of the Weaver have no row, and their \
         words are the implementation's. The refusals are checked in the order \
         they are listed, and the first that fails is the one written. A \
         refusal never carries a value of the document or of the environment: \
         it names members and variables.";
      services = [ Gateway; Archivist; Dispatcher; Smelter ];
      line = "[fatal] {refusal}";
      exit_code = 1;
      refusals =
        [
          {
            name = "unnamed";
            situation =
              "Started without `--config <path>` or `--config=<path>` naming a \
               path.";
            refusal =
              "The {service}'s configuration document is not named: start it \
               with --config <path>";
          };
          {
            name = "unreadable";
            situation =
              "The path names no file the service can read: `{path}` is the \
               path as it was given, and `{reason}` the system's reason, which \
               varies.";
            refusal =
              "Cannot read the {service}'s configuration document at {path} \
               ({reason}). The launcher writes it; a {service} started another \
               way is given one ({schema} in protocol/specs/).";
          };
          {
            name = "not-json";
            situation =
              "The file is not JSON: `{path}` is the path as it was given, and \
               `{reason}` the parser's reason, which varies.";
            refusal = "{path} is not JSON: {reason}";
          };
          {
            name = "invalid";
            situation =
              "The document is not its schema's: `{path}` is the path as it \
               was given, and `{fault}` the document's first fault, named as a \
               payload's is (TRANSPORT-CONTRACT.md § Identity), in the words \
               definitions/tables/client/fault_words.ml says one in. A \
               Gateway's `signal` of `nats` with no `servers`, which its \
               schema does not refuse, `lacks` `signal.servers`.";
            refusal =
              "{path} is not a {service} configuration document ({schema}): \
               {fault}";
          };
          {
            name = "no-service-account";
            situation =
              "`XYNOLOG_OIDC_CLIENT_ID` or `XYNOLOG_OIDC_CLIENT_SECRET` is \
               unset or empty: `{missing}` is each that is, in that order, \
               joined by ` and `.";
            refusal =
              "{missing} not set — this {service} has no service account to \
               sign in with.\n\
               The launcher passes both for each service it starts; a \
               {service} started another way needs the client its realm \
               registers for it (XYNOLOG_OIDC_CLIENT_ID=xynolog-{service}).";
          };
          {
            name = "unset";
            situation =
              "A member of the document names an environment variable that is \
               unset or empty: `{field}` is the member's JSON pointer, and \
               `{name}` the variable.";
            refusal =
              "{field} names the environment variable {name}, which is not set";
          };
        ];
    }
