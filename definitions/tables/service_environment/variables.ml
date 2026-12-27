open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Service_environment_variables

let v =
  Author.table "service-environment" "variables" ~stamp
    {
      comment =
        "Every environment variable a Xynolog service reads, beside its \
         configuration document (GatewayConfig, DispatcherConfig, \
         ArchivistConfig, LibrarianConfig, WeaverConfig, SmelterConfig, \
         WorkerConfig) and the variables that document names (the gateway's \
         signal.userEnv and signal.passwordEnv, the dispatcher's queue.userEnv \
         and queue.passwordEnv, the Librarian's, the Weaver's and the \
         Smelter's secrets for their stores and providers, and the keys a \
         worker's engines name by apiKeyEnv). A service, in any language, \
         reads the rows that list it and no variable the table does not list \
         for it — beyond the standard OTEL_* variables an OpenTelemetry SDK \
         reads on its own, and the options variable of the allocator it links \
         (jemalloc's _RJEM_MALLOC_CONF, which it reads before any of its code \
         runs), which the table neither promises nor refuses. `services` names \
         the services that read each. `readBy` says what reads it: `service`, \
         the service's own code, Xynolog's SDK and libraries among it — which, \
         for a service written in Rust, the images repository's \
         `scripts/check-service-environment.mjs`, which its CI runs, scans in \
         both directions, over its crate and every workspace and SDK crate it \
         links: a read not listed for that service fails it, and so does a row \
         nothing in it reads; `opentelemetry`, the OpenTelemetry SDK. `sdk` \
         says whether every Xynolog SDK reads it, in every process it runs in, \
         a service's or any other: an SDK, in any language, reads the rows \
         that say so and no other variable of the table's, so a census can \
         hold each SDK's reader to them. `providedBy` says what sets each \
         where the launcher runs the service: `launcher`, `image` (the image \
         or its supervisor sets it; checked there), or `operator` (nothing \
         sets it; an operator may). A service's conformance suite sets only \
         the rows that list it, and exercises each by name; one gateway case \
         also sets a variable a runtime would read for itself \
         (TOKIO_WORKER_THREADS), to show that it changes nothing.";
      variables =
        [
          {
            name = "JWT_SECRET";
            services = [ Gateway ];
            read_by = Service;
            sdk = false;
            provided_by = Launcher;
            required = true;
            effect_ =
              "The gateway's signing key ring: comma-separated keys of at \
               least 32 characters, whitespace around each ignored. Media \
               tokens are signed with the first key, and a media token signed \
               with any key is accepted. Unset, or with a key shorter than 32 \
               characters, the gateway refuses to start.";
          };
          {
            name = "XYNOLOG_OIDC_CLIENT_ID";
            services =
              [ Gateway; Dispatcher; Archivist; Librarian; Weaver; Smelter ];
            read_by = Service;
            sdk = false;
            provided_by = Launcher;
            required = true;
            effect_ =
              "The client id of the service's own account at the issuer, whose \
               token the service signs in with: the gateway's reaches the \
               Archivist, and every other service's is its bearer at the bus. \
               Unset, the service refuses to start.";
          };
          {
            name = "XYNOLOG_OIDC_CLIENT_SECRET";
            services =
              [ Gateway; Dispatcher; Archivist; Librarian; Weaver; Smelter ];
            read_by = Service;
            sdk = false;
            provided_by = Launcher;
            required = true;
            effect_ =
              "That account's secret. Unset, the service refuses to start, and \
               its output never carries the value.";
          };
          {
            name = "XYNOLOG_OIDC_CLIENT_KEY";
            services = [ Worker ];
            read_by = Service;
            sdk = false;
            provided_by = Launcher;
            required = true;
            effect_ =
              "The worker's key: an RSA private key, PEM and unencrypted, \
               whose public half each knowledge base's issuer holds on the \
               client the worker's document names there. Each sign-in carries \
               an assertion signed with it (private_key_jwt), and no secret. \
               Unset or empty, a key it cannot read, or one that is not RSA, \
               the worker refuses to start (WORKER-SERVICE.md B3).";
          };
          {
            name = "OTEL_EXPORTER_OTLP_ENDPOINT";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Launcher;
            required = false;
            effect_ =
              "The OTLP/HTTP collector spans and metrics are exported to. \
               Unset, with OTEL_CONSOLE_EXPORTER not `true`, nothing is \
               exported.";
          };
          {
            name = "OTEL_SERVICE_NAME";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Operator;
            required = false;
            effect_ =
              "The `service.name` exported spans and metrics carry; `xynolog-` \
               and the service's name, such as `xynolog-gateway`, when unset.";
          };
          {
            name = "OTEL_SDK_DISABLED";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Operator;
            required = false;
            effect_ = "`true` exports nothing, whatever else is set.";
          };
          {
            name = "OTEL_CONSOLE_EXPORTER";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Operator;
            required = false;
            effect_ =
              "`true`, with no OTEL_EXPORTER_OTLP_ENDPOINT, writes spans and \
               metrics to the service's output instead of exporting them.";
          };
          {
            name = "OTEL_METRICS_EXPORTER";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Operator;
            required = false;
            effect_ =
              "`console` writes metrics to the service's output, while spans \
               still go to OTEL_EXPORTER_OTLP_ENDPOINT.";
          };
          {
            name = "OTEL_METRIC_EXPORT_INTERVAL";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Operator;
            required = false;
            effect_ =
              "Milliseconds between metric exports; 30000 when unset or not a \
               positive integer.";
          };
          {
            name = "OTEL_BSP_SCHEDULE_DELAY";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Opentelemetry;
            sdk = false;
            provided_by = Operator;
            required = false;
            effect_ =
              "Milliseconds a finished span waits to be exported in a batch; \
               5000 when unset.";
          };
          {
            name = "XYNOLOG_BUS_LOG";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = true;
            provided_by = Operator;
            required = false;
            effect_ =
              "Any non-empty value writes one `[bus <op>] <channel> …` line to \
               the process's stderr for each frame it sends, accepts, receives \
               or delivers, and each content read: a service's, and any other \
               process an SDK runs in, a client's or a script's \
               (contract/EVENT-BUS.md § Wire format: the bus log).";
          };
          {
            name = "SUPERVISE_EVENTS";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Image;
            required = false;
            effect_ =
              "The supervisor's events log, one `starting <SUPERVISE_NAME>` \
               line per life of the process. With SUPERVISE_NAME, the service \
               reports `xynolog.process.restarts` from it: its lives, less \
               one. Without either, the metric does not exist.";
          };
          {
            name = "SUPERVISE_NAME";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Librarian;
                Weaver;
                Smelter;
                Worker;
              ];
            read_by = Service;
            sdk = false;
            provided_by = Image;
            required = false;
            effect_ =
              "The name the supervisor records each life under, in \
               SUPERVISE_EVENTS.";
          };
          {
            name = "PATH";
            services = [ Worker ];
            read_by = Service;
            sdk = false;
            provided_by = Image;
            required = false;
            effect_ =
              "Where a worker whose document has an entry that reads files \
               finds `tesseract`, the first of that name \
               (contract/WORKER-SERVICE.md W5). Without one there it refuses \
               to start. It finds no other program by it, and hands it to \
               none.";
          };
        ];
    }
