open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Sdk_telemetry_telemetry

let v =
  Author.table "sdk-telemetry" "telemetry" ~stamp
    {
      comment =
        "The telemetry a Xynolog SDK's transports export over OTLP, in any \
         language, when the process they run in exports at all: every span and \
         metric, the transport it comes from, its kind, and the attributes it \
         carries. `transport` is `bus` (the stream and emits) or `content` \
         (uploads and reads). The SDK conformance suite holds each SDK to this \
         table from outside: every row must arrive from its driver, of the \
         listed kind, with every attribute not marked `only`, and whatever \
         arrives under a row's name must carry only that row's attributes. A \
         service that reaches the bus through an SDK exports the rows of the \
         transports it uses; definitions/tables/service_telemetry/telemetry.ml \
         names such services under `sdk`, each with the transports it uses or, \
         of a transport it uses part of, the rows it exports, and their suites \
         hold them to both tables. `xynolog.bus.sent` counts the emits a \
         client sent; the emits a gateway accepted are `xynolog.bus.emit`, a \
         row of that table, so that neither is counted as the other and the \
         difference between them shows. In a span name, `{channel}` is the bus \
         channel. Span kinds are OTLP's; a metric's `instrument` is `counter` \
         (a monotonic sum). The optional thread.id attribute is runtime \
         metadata supplied automatically by some host OpenTelemetry APIs.";
      spans =
        [
          {
            name = "bus.emit:{channel}";
            transport = Bus;
            kind = Producer;
            meaning =
              "A frame the client sent, in the trace of the work that sent it.";
            attributes =
              [
                { key = "bus.channel"; only = None; values = None };
                {
                  key = "bus.scope";
                  only = Some "on a frame in a resource scope";
                  values = None;
                };
                {
                  key = "thread.id";
                  only =
                    Some
                      "when the host OpenTelemetry API supplies its runtime \
                       thread identity";
                  values = None;
                };
              ];
          };
          {
            name = "bus.recv:{channel}";
            transport = Bus;
            kind = Consumer;
            meaning =
              "A frame the client received, and the work done for it, in the \
               trace the frame was sent under. A frame sent under no trace is \
               received in a span with no parent, the root of a trace of its \
               own, and its work continues that trace when the installed \
               tracer records the span \
               (definitions/schemas/client/types/delivered.ml `trace`).";
            attributes =
              [
                { key = "bus.channel"; only = None; values = None };
                {
                  key = "bus.scope";
                  only = Some "on a frame in a resource scope";
                  values = None;
                };
                {
                  key = "thread.id";
                  only =
                    Some
                      "when the host OpenTelemetry API supplies its runtime \
                       thread identity";
                  values = None;
                };
              ];
          };
          {
            name = "content.put";
            transport = Content;
            kind = Client;
            meaning =
              "An upload: of a resource, with its further files if it has any, \
               or of one more representation of a resource.";
            attributes =
              [
                { key = "content.format"; only = None; values = None };
                {
                  key = "content.size_bytes";
                  only =
                    Some
                      "when each of the upload's ByteSources states its \
                       length: all of them together";
                  values = None;
                };
                {
                  key = "thread.id";
                  only =
                    Some
                      "when the host OpenTelemetry API supplies its runtime \
                       thread identity";
                  values = None;
                };
              ];
          };
          {
            name = "content.get";
            transport = Content;
            kind = Client;
            meaning = "A read of a resource's bytes.";
            attributes =
              [
                { key = "resource.id"; only = None; values = None };
                {
                  key = "content.stream";
                  only = Some "on a read taken as a stream";
                  values = Some [ Boolean true ];
                };
                {
                  key = "thread.id";
                  only =
                    Some
                      "when the host OpenTelemetry API supplies its runtime \
                       thread identity";
                  values = None;
                };
              ];
          };
          {
            name = "content.get_graph";
            transport = Content;
            kind = Client;
            meaning = "A read of a resource's description.";
            attributes =
              [
                { key = "resource.id"; only = None; values = None };
                {
                  key = "thread.id";
                  only =
                    Some
                      "when the host OpenTelemetry API supplies its runtime \
                       thread identity";
                  values = None;
                };
              ];
          };
          {
            name = "content.get_anchored_text";
            transport = Content;
            kind = Client;
            meaning = "A read of a resource's anchored text.";
            attributes =
              [
                { key = "resource.id"; only = None; values = None };
                {
                  key = "thread.id";
                  only =
                    Some
                      "when the host OpenTelemetry API supplies its runtime \
                       thread identity";
                  values = None;
                };
              ];
          };
          {
            name = "content.get_annotations";
            transport = Content;
            kind = Client;
            meaning = "A read of a resource's annotations.";
            attributes =
              [
                { key = "resource.id"; only = None; values = None };
                {
                  key = "thread.id";
                  only =
                    Some
                      "when the host OpenTelemetry API supplies its runtime \
                       thread identity";
                  values = None;
                };
              ];
          };
        ];
      metrics =
        [
          {
            name = "xynolog.bus.sent";
            transport = Bus;
            instrument = Counter;
            meaning = "Emits the client sent.";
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
        ];
    }
