open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Service_telemetry_telemetry

let v =
  Author.table "service-telemetry" "telemetry" ~stamp
    {
      comment =
        "The telemetry each Xynolog service exports over OTLP, in any \
         language: every span and metric, the services that export it, its \
         kind, and the attributes it carries. A service exports the rows that \
         list it and no others. Each service's conformance suite holds it to \
         this table from outside, in both directions: every span and metric \
         its observability cases receive must be a row listing the service, of \
         the listed kind, carrying only listed attribute keys (and, where a \
         row lists values, only those values); and every row listing it whose \
         `when` is `export` or `traffic` must arrive, with every attribute not \
         marked `only`. `when`: `export` — whenever export is on; `traffic` — \
         once the service's observability cases' traffic has run; `supervised` \
         — only under the supervisor (SUPERVISE_EVENTS and SUPERVISE_NAME \
         set), checked by the environment cases; `fatal` — only on a fatal \
         error, which no case causes. `planes`, where given, names the only \
         signal planes a gateway row arrives on. `sdk` names the services that \
         reach the bus through an SDK, and for each the SDK transports it \
         uses, or, of a transport it uses part of, the rows it exports, by \
         name: such a service also exports the rows \
         definitions/tables/sdk_telemetry/telemetry.ml lists for those \
         transports, and those rows, and its suite holds it to both tables as \
         one. In a span name, `{channel}` is the bus channel. `{jobType}` is \
         the job's type. Span kinds are OTLP's; a metric's `instrument` is \
         `counter` (a monotonic sum), `up-down counter` (a non-monotonic sum), \
         `gauge` or `histogram`. `resource` lists the attributes of the \
         resource every span and metric of a service is exported under, and \
         the services that carry each: a service's resource carries exactly \
         the keys listed for it.";
      sdk =
        [
          (Dispatcher, [ "bus" ]);
          (Archivist, [ "bus" ]);
          (Worker, [ "bus"; "content.put"; "content.get" ]);
          (Weaver, [ "bus" ]);
          (Smelter, [ "bus" ]);
          (Librarian, [ "bus"; "content.get" ]);
        ];
      resource =
        [
          {
            key = "service.name";
            services =
              [
                Archivist;
                Dispatcher;
                Gateway;
                Librarian;
                Smelter;
                Weaver;
                Worker;
              ];
            meaning =
              "The service's name: what `OTEL_SERVICE_NAME` says, or, when it \
               is unset, `default` with `{service}` the service's name.";
            default = Some "xynolog-{service}";
          };
          {
            key = "service.version";
            services =
              [
                Archivist;
                Dispatcher;
                Gateway;
                Librarian;
                Smelter;
                Weaver;
                Worker;
              ];
            meaning = "The version of Xynolog the service was built as.";
            default = None;
          };
          {
            key = "xynolog.kb";
            services =
              [ Gateway; Dispatcher; Archivist; Librarian; Smelter; Weaver ];
            meaning =
              "The DID of the knowledge base the service serves: `kb_did` of \
               its document's `kb.domain`, or, for the Archivist, which reads \
               what the knowledge base says of itself from its tree, of the \
               `site.domain` its committed `.xynolog/config.yaml` names. A \
               service that serves several knowledge bases names none in its \
               resource, and carries `xynolog.kb` instead on each span and \
               data point of its own rows that list it: the DID of the \
               knowledge base whose job the work was.";
            default = None;
          };
        ];
      spans =
        [
          {
            name = "bus.dispatch:{channel}";
            services = [ Gateway ];
            kind = Server;
            when_ = Traffic;
            meaning =
              "An emit the gateway accepted, in the caller's trace when the \
               request carried one.";
            attributes = [ { key = "bus.channel"; only = None; values = None } ];
          };
          {
            name = "sse.deliver:{channel}";
            services = [ Gateway ];
            kind = Producer;
            when_ = Traffic;
            meaning =
              "A correlated reply written to the stream of the client whose \
               request it answers.";
            attributes =
              [
                { key = "bus.channel"; only = None; values = None };
                { key = "bus.cid"; only = None; values = None };
                {
                  key = "bus.scope";
                  only = Some "on a reply in a resource scope";
                  values = None;
                };
              ];
          };
          {
            name = "content.get.server";
            services = [ Gateway ];
            kind = Server;
            when_ = Traffic;
            meaning = "A read of a resource's bytes.";
            attributes = [ { key = "resource.id"; only = None; values = None } ];
          };
          {
            name = "content.put.server";
            services = [ Gateway ];
            kind = Server;
            when_ = Traffic;
            meaning = "An upload.";
            attributes = [];
          };
          {
            name = "archivist.resources.record";
            services = [ Gateway ];
            kind = Client;
            when_ = Traffic;
            meaning = "An upload forwarded to the Archivist.";
            attributes =
              [
                {
                  key = "peer.service";
                  only = None;
                  values = Some [ String "archivist" ];
                };
              ];
          };
          {
            name = "archivist.resources.describe";
            services = [ Gateway ];
            kind = Client;
            when_ = Traffic;
            meaning = "A JSON-LD description asked of the Archivist.";
            attributes =
              [
                {
                  key = "peer.service";
                  only = None;
                  values = Some [ String "archivist" ];
                };
              ];
          };
          {
            name = "archivist.resources.annotations";
            services = [ Gateway ];
            kind = Client;
            when_ = Traffic;
            meaning = "A resource's annotations asked of the Archivist.";
            attributes =
              [
                {
                  key = "peer.service";
                  only = None;
                  values = Some [ String "archivist" ];
                };
              ];
          };
          {
            name = "archivist.conversations.get";
            services = [ Gateway ];
            kind = Client;
            when_ = Traffic;
            meaning = "A conversation, or a run of one, asked of the Archivist.";
            attributes =
              [
                {
                  key = "peer.service";
                  only = None;
                  values = Some [ String "archivist" ];
                };
              ];
          };
          {
            name = "archivist.content.get";
            services = [ Gateway ];
            kind = Client;
            when_ = Traffic;
            meaning = "Bytes read from the Archivist.";
            attributes =
              [
                {
                  key = "peer.service";
                  only = None;
                  values = Some [ String "archivist" ];
                };
              ];
          };
          {
            name = "archivist.events.replay";
            services = [ Gateway ];
            kind = Client;
            when_ = Traffic;
            meaning =
              "A scope's persisted events read from the Archivist for a replay.";
            attributes =
              [
                {
                  key = "peer.service";
                  only = None;
                  values = Some [ String "archivist" ];
                };
              ];
          };
          {
            name = "job:{jobType}";
            services = [ Worker ];
            kind = Consumer;
            when_ = Traffic;
            meaning =
              "A job a worker held, from the claim that handed it over to its \
               conclusion.";
            attributes =
              [
                {
                  key = "job.type";
                  only = None;
                  values = Some [ String "mark"; String "yield" ];
                };
                {
                  key = "job.motivation";
                  only = Some "on a mark job";
                  values =
                    Some
                      [
                        String "highlighting";
                        String "commenting";
                        String "assessing";
                        String "linking";
                        String "tagging";
                      ];
                };
                {
                  key = "job.yields";
                  only = Some "on a yield job";
                  values = Some [ String "resource"; String "anchored-text" ];
                };
                { key = "job.id"; only = None; values = None };
                { key = "resource.id"; only = None; values = None };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "detection:prepare";
            services = [ Worker ];
            kind = Internal;
            when_ = Traffic;
            meaning =
              "A mark job's reading of its resource: the description's media \
               type, and the text read by it.";
            attributes =
              [
                { key = "resource.id"; only = None; values = None };
                { key = "media.type"; only = None; values = None };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "inference:structured";
            services = [ Worker ];
            kind = Internal;
            when_ = Traffic;
            meaning =
              "One generation a worker asked of its provider for an array of \
               objects, from the request to its answer or its time bound.";
            attributes =
              [
                {
                  key = "inference.provider";
                  only = None;
                  values =
                    Some
                      [
                        String "anthropic";
                        String "google";
                        String "llamacpp";
                        String "ollama";
                        String "openai";
                        String "together";
                        String "vllm";
                      ];
                };
                { key = "inference.model"; only = None; values = None };
                { key = "inference.max_tokens"; only = None; values = None };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "inference:text";
            services = [ Worker ];
            kind = Internal;
            when_ = Traffic;
            meaning =
              "One generation a worker asked of its provider for text, from \
               the request to its answer or its time bound.";
            attributes =
              [
                {
                  key = "inference.provider";
                  only = None;
                  values =
                    Some
                      [
                        String "anthropic";
                        String "google";
                        String "llamacpp";
                        String "ollama";
                        String "openai";
                        String "together";
                        String "vllm";
                      ];
                };
                { key = "inference.model"; only = None; values = None };
                { key = "inference.max_tokens"; only = None; values = None };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
        ];
      metrics =
        [
          {
            name = "xynolog.bus.emit";
            services = [ Gateway ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning = "Emits the gateway accepted.";
            attributes =
              [
                { key = "bus.channel"; only = None; values = None };
                {
                  key = "bus.scope";
                  only = Some "on an emit in a resource scope";
                  values = None;
                };
              ];
          };
          {
            name = "xynolog.bus.reply.suppressed";
            services = [ Gateway ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "Correlated replies withheld from a subscriber that did not ask \
               for them.";
            attributes = [ { key = "bus.channel"; only = None; values = None } ];
          };
          {
            name = "xynolog.bus.resume_gap";
            services = [ Gateway ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning = "Resumes answered with a gap, by the gap's reason.";
            attributes =
              [ { key = "bus.resume_gap.reason"; only = None; values = None } ];
          };
          {
            name = "xynolog.bus.unanswerable";
            services = [ Gateway ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = Some [ In_process ];
            meaning =
              "Requests no participant could answer; only a plane that can \
               count subscribers counts them.";
            attributes = [ { key = "bus.channel"; only = None; values = None } ];
          };
          {
            name = "xynolog.sse.subscribers";
            services = [ Gateway ];
            instrument = Up_down_counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning = "Open bus streams.";
            attributes = [];
          };
          {
            name = "xynolog.gateway.refused";
            services = [ Gateway ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "Requests a limit refused — a principal's streams or emit \
               bucket, a client's unanswered requests, the process's queued \
               bytes, the requests a holder has had refused — and connections \
               closed at its connection cap.";
            attributes =
              [
                {
                  key = "refused.reason";
                  only = None;
                  values =
                    Some
                      [
                        String "streams";
                        String "emit-rate";
                        String "unanswered-requests";
                        String "capacity";
                        String "refusal-rate";
                        String "connections";
                      ];
                };
              ];
          };
          {
            name = "xynolog.gateway.unauthenticated";
            services = [ Gateway ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "Requests answered 401, by why: no bearer token, a bearer token \
               refused, a media token refused.";
            attributes =
              [
                {
                  key = "unauthenticated.reason";
                  only = None;
                  values =
                    Some
                      [
                        String "missing_token";
                        String "invalid_token";
                        String "invalid_media_token";
                      ];
                };
              ];
          };
          {
            name = "xynolog.bus.correlation.size";
            services = [ Gateway ];
            instrument = Gauge;
            unit = None;
            when_ = Export;
            planes = None;
            meaning = "Outstanding request claims, and the cap on them.";
            attributes =
              [
                {
                  key = "correlation.kind";
                  only = None;
                  values = Some [ String "claims"; String "claims_max" ];
                };
              ];
          };
          {
            name = "xynolog.process.start_time";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Worker;
                Weaver;
                Smelter;
                Librarian;
              ];
            instrument = Gauge;
            unit = Some S;
            when_ = Export;
            planes = None;
            meaning = "When the process started.";
            attributes = [];
          };
          {
            name = "xynolog.runtime.event_loop.lag";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Worker;
                Weaver;
                Smelter;
                Librarian;
              ];
            instrument = Gauge;
            unit = Some Ms;
            when_ = Export;
            planes = None;
            meaning =
              "Time the process could not serve anything, over the last export \
               interval.";
            attributes =
              [
                {
                  key = "lag.stat";
                  only = None;
                  values = Some [ String "mean"; String "p99"; String "max" ];
                };
              ];
          };
          {
            name = "xynolog.runtime.heap";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Worker;
                Weaver;
                Smelter;
                Librarian;
              ];
            instrument = Gauge;
            unit = Some By;
            when_ = Export;
            planes = None;
            meaning = "Memory in use, allocated, allowed, and resident.";
            attributes =
              [
                {
                  key = "heap.stat";
                  only = None;
                  values =
                    Some
                      [
                        String "used";
                        String "total";
                        String "limit";
                        String "rss";
                      ];
                };
              ];
          };
          {
            name = "xynolog.process.restarts";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Worker;
                Weaver;
                Smelter;
                Librarian;
              ];
            instrument = Gauge;
            unit = None;
            when_ = Supervised;
            planes = None;
            meaning = "Lives the supervisor recorded, less one.";
            attributes = [];
          };
          {
            name = "xynolog.process.abnormal_exit";
            services =
              [
                Gateway;
                Dispatcher;
                Archivist;
                Worker;
                Weaver;
                Smelter;
                Librarian;
              ];
            instrument = Counter;
            unit = None;
            when_ = Fatal;
            planes = None;
            meaning = "A fatal error, just before the process exits.";
            attributes =
              [
                {
                  key = "reason";
                  only = None;
                  values =
                    Some
                      [
                        String "uncaughtException"; String "unhandledRejection";
                      ];
                };
              ];
          };
          {
            name = "xynolog.job.queue.size";
            services = [ Dispatcher ];
            instrument = Gauge;
            unit = None;
            when_ = Export;
            planes = None;
            meaning = "The jobs in the queue, by status.";
            attributes =
              [
                {
                  key = "job.status";
                  only = None;
                  values =
                    Some
                      [
                        String "pending";
                        String "running";
                        String "complete";
                        String "failed";
                        String "cancelled";
                      ];
                };
              ];
          };
          {
            name = "xynolog.job.queue.kept_back";
            services = [ Dispatcher ];
            instrument = Gauge;
            unit = None;
            when_ = Export;
            planes = None;
            meaning =
              "The pending jobs that are kept back until their resource has \
               what they need. They are among the pending of \
               xynolog.job.queue.size.";
            attributes = [];
          };
          {
            name = "xynolog.job.rule.resources";
            services = [ Dispatcher ];
            instrument = Gauge;
            unit = None;
            when_ = Export;
            planes = None;
            meaning =
              "The resources that lack what a rule says should exist, by what \
               the dispatcher last found of each. `waits`: a job that makes it \
               is open. `later`: it is asked for again once a day has passed. \
               `gives-up`: it is not asked for again, which is the number to \
               watch.";
            attributes =
              [
                { key = "job.rule"; only = None; values = None };
                {
                  key = "job.rule.outcome";
                  only = None;
                  values =
                    Some [ String "waits"; String "later"; String "gives-up" ];
                };
              ];
          };
          {
            name = "xynolog.vector.index.size";
            services = [ Smelter ];
            instrument = Gauge;
            unit = None;
            when_ = Export;
            planes = None;
            meaning =
              "Points the vector index holds, of resources and of annotations \
               together.";
            attributes = [];
          };
          {
            name = "xynolog.archivist.fact_pump.depth";
            services = [ Archivist ];
            instrument = Gauge;
            unit = None;
            when_ = Export;
            planes = None;
            meaning =
              "Events appended to the record and not yet published on the bus. \
               Zero at rest; a rising floor means publishing is behind its \
               transport.";
            attributes = [];
          };
          {
            name = "xynolog.git.duration";
            services = [ Archivist ];
            instrument = Histogram;
            unit = Some Ms;
            when_ = Traffic;
            planes = None;
            meaning =
              "How long each git command the staging driver ran took, the \
               failing ones too.";
            attributes =
              [
                {
                  key = "git.command";
                  only = None;
                  values = Some [ String "add"; String "rev-parse" ];
                };
              ];
          };
          {
            name = "xynolog.git.staging.failures";
            services = [ Archivist ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "Staging degradations: changes recorded and not staged, by why.";
            attributes =
              [
                {
                  key = "reason";
                  only = None;
                  values = Some [ String "index-lock"; String "other" ];
                };
              ];
          };
          {
            name = "xynolog.job.outcome";
            services = [ Worker ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning = "The jobs a worker concluded, by how.";
            attributes =
              [
                {
                  key = "job.type";
                  only = None;
                  values = Some [ String "mark"; String "yield" ];
                };
                {
                  key = "job.motivation";
                  only = Some "on a mark job";
                  values =
                    Some
                      [
                        String "highlighting";
                        String "commenting";
                        String "assessing";
                        String "linking";
                        String "tagging";
                      ];
                };
                {
                  key = "job.yields";
                  only = Some "on a yield job";
                  values = Some [ String "resource"; String "anchored-text" ];
                };
                {
                  key = "job.outcome";
                  only = None;
                  values =
                    Some
                      [
                        String "completed"; String "failed"; String "cancelled";
                      ];
                };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "xynolog.job.duration";
            services = [ Worker ];
            instrument = Histogram;
            unit = Some Ms;
            when_ = Traffic;
            planes = None;
            meaning = "How long a worker held a job.";
            attributes =
              [
                {
                  key = "job.type";
                  only = None;
                  values = Some [ String "mark"; String "yield" ];
                };
                {
                  key = "job.motivation";
                  only = Some "on a mark job";
                  values =
                    Some
                      [
                        String "highlighting";
                        String "commenting";
                        String "assessing";
                        String "linking";
                        String "tagging";
                      ];
                };
                {
                  key = "job.yields";
                  only = Some "on a yield job";
                  values = Some [ String "resource"; String "anchored-text" ];
                };
                {
                  key = "job.outcome";
                  only = None;
                  values =
                    Some
                      [
                        String "completed"; String "failed"; String "cancelled";
                      ];
                };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "xynolog.inference.calls";
            services = [ Worker; Librarian ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "The generations a service asked of its providers, by how each \
               ended.";
            attributes =
              [
                {
                  key = "inference.provider";
                  only = None;
                  values =
                    Some
                      [
                        String "anthropic";
                        String "google";
                        String "llamacpp";
                        String "ollama";
                        String "openai";
                        String "together";
                        String "vllm";
                      ];
                };
                { key = "inference.model"; only = None; values = None };
                {
                  key = "inference.outcome";
                  only = None;
                  values = Some [ String "success"; String "error" ];
                };
              ];
          };
          {
            name = "xynolog.inference.duration";
            services = [ Worker; Librarian ];
            instrument = Histogram;
            unit = Some Ms;
            when_ = Traffic;
            planes = None;
            meaning = "How long each generation took, the failing ones too.";
            attributes =
              [
                {
                  key = "inference.provider";
                  only = None;
                  values =
                    Some
                      [
                        String "anthropic";
                        String "google";
                        String "llamacpp";
                        String "ollama";
                        String "openai";
                        String "together";
                        String "vllm";
                      ];
                };
                { key = "inference.model"; only = None; values = None };
                {
                  key = "inference.outcome";
                  only = None;
                  values = Some [ String "success"; String "error" ];
                };
              ];
          };
          {
            name = "xynolog.inference.tokens";
            services = [ Worker; Librarian ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "The tokens a provider reported for a generation, read and \
               written. A generation whose provider reports none adds nothing.";
            attributes =
              [
                {
                  key = "inference.provider";
                  only = None;
                  values =
                    Some
                      [
                        String "anthropic";
                        String "google";
                        String "llamacpp";
                        String "ollama";
                        String "openai";
                        String "together";
                        String "vllm";
                      ];
                };
                { key = "inference.model"; only = None; values = None };
                {
                  key = "inference.direction";
                  only = None;
                  values = Some [ String "input"; String "output" ];
                };
              ];
          };
          {
            name = "xynolog.detection.calls";
            services = [ Worker ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "The generations a mark job made, by what asked, how each ended, \
               how many times its piece had been halved, and whether it was \
               the second asking of a piece too small to halve.";
            attributes =
              [
                {
                  key = "detection.label";
                  only = None;
                  values =
                    Some
                      [
                        String "highlight";
                        String "comment";
                        String "assessment";
                        String "tag";
                        String "reference";
                      ];
                };
                {
                  key = "detection.outcome";
                  only = None;
                  values =
                    Some
                      [
                        String "success";
                        String "truncated";
                        String "timeout";
                        String "collapsed";
                        String "error";
                      ];
                };
                { key = "detection.depth"; only = None; values = None };
                {
                  key = "detection.reroll";
                  only = None;
                  values = Some [ Boolean true; Boolean false ];
                };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "xynolog.detection.call.duration";
            services = [ Worker ];
            instrument = Histogram;
            unit = Some Ms;
            when_ = Traffic;
            planes = None;
            meaning =
              "How long each of those generations took, the failing ones too.";
            attributes =
              [
                {
                  key = "detection.label";
                  only = None;
                  values =
                    Some
                      [
                        String "highlight";
                        String "comment";
                        String "assessment";
                        String "tag";
                        String "reference";
                      ];
                };
                {
                  key = "detection.outcome";
                  only = None;
                  values =
                    Some
                      [
                        String "success";
                        String "truncated";
                        String "timeout";
                        String "collapsed";
                        String "error";
                      ];
                };
                { key = "detection.depth"; only = None; values = None };
                {
                  key = "detection.reroll";
                  only = None;
                  values = Some [ Boolean true; Boolean false ];
                };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "xynolog.detection.call.items";
            services = [ Worker ];
            instrument = Histogram;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "The proposals each of those generations returned; none, for one \
               that failed.";
            attributes =
              [
                {
                  key = "detection.label";
                  only = None;
                  values =
                    Some
                      [
                        String "highlight";
                        String "comment";
                        String "assessment";
                        String "tag";
                        String "reference";
                      ];
                };
                {
                  key = "detection.outcome";
                  only = None;
                  values =
                    Some
                      [
                        String "success";
                        String "truncated";
                        String "timeout";
                        String "collapsed";
                        String "error";
                      ];
                };
                { key = "detection.depth"; only = None; values = None };
                {
                  key = "detection.reroll";
                  only = None;
                  values = Some [ Boolean true; Boolean false ];
                };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "xynolog.detection.call.tokens";
            services = [ Worker ];
            instrument = Histogram;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "The tokens a provider reported for each of those generations, \
               read and written. A generation whose provider reports none adds \
               nothing.";
            attributes =
              [
                {
                  key = "detection.label";
                  only = None;
                  values =
                    Some
                      [
                        String "highlight";
                        String "comment";
                        String "assessment";
                        String "tag";
                        String "reference";
                      ];
                };
                {
                  key = "detection.outcome";
                  only = None;
                  values =
                    Some
                      [
                        String "success";
                        String "truncated";
                        String "timeout";
                        String "collapsed";
                        String "error";
                      ];
                };
                { key = "detection.depth"; only = None; values = None };
                {
                  key = "detection.reroll";
                  only = None;
                  values = Some [ Boolean true; Boolean false ];
                };
                {
                  key = "detection.direction";
                  only = None;
                  values = Some [ String "input"; String "output" ];
                };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "xynolog.detection.anchors";
            services = [ Worker ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "The spans a mark job anchored in its text, by how each was \
               found.";
            attributes =
              [
                {
                  key = "detection.label";
                  only = None;
                  values =
                    Some
                      [
                        String "highlight";
                        String "comment";
                        String "assessment";
                        String "tag";
                        String "reference";
                      ];
                };
                {
                  key = "anchor.method";
                  only = None;
                  values =
                    Some
                      [
                        String "unique-match";
                        String "context-recovered";
                        String "first-of-many";
                        String "fuzzy-match";
                      ];
                };
                { key = "xynolog.kb"; only = None; values = None };
              ];
          };
          {
            name = "xynolog.gather.degraded";
            services = [ Librarian ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "Gathers that went without something, by what each went without: \
               the graph, which did not come to hold the resource; the vector \
               index, which failed or did not settle in time; or what a model \
               failed to give, which is the summary and suggestions of a \
               resource, the summary of the resource an annotation links to, \
               or the relationship sentence.";
            attributes =
              [
                {
                  key = "projection";
                  only = None;
                  values =
                    Some
                      [
                        String "graph";
                        String "vectors";
                        String "suggestions";
                        String "summary";
                        String "relationship";
                      ];
                };
              ];
          };
          {
            name = "xynolog.search.degraded";
            services = [ Librarian ];
            instrument = Counter;
            unit = None;
            when_ = Traffic;
            planes = None;
            meaning =
              "Searches answered without something, by what each went without: \
               what the vector index holds, where the embedding or the index \
               failed; or the scores a model gives the candidates of a \
               reference, where the model failed.";
            attributes =
              [
                {
                  key = "source";
                  only = None;
                  values = Some [ String "vectors"; String "scores" ];
                };
              ];
          };
        ];
    }
