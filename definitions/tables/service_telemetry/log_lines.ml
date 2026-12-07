open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Service_telemetry_log_lines

let v =
  Author.table "service-telemetry" "log-lines" ~stamp
    {
      comment =
        "The lines a service writes to its log, and the supervisor's line it \
         reads. THE LOGGER of a service whose document names a LogFormat \
         writes one line to stdout for each thing it logs at or above its \
         LogLevel. A `json` line is one JSON object: its `first` members, the \
         level's name in lower case and the message; then the fields the line \
         was logged with; then `requestId`, the request's id \
         (definitions/tables/gateway/response_headers.ml's `requestId`), on a \
         line logged while a request was answered; then the active trace's id \
         and span's id in lower-case hex, 32 and 16 digits, on a line logged \
         inside one; and `last`, the moment in UTC as RFC 3339 with \
         milliseconds. A `simple` line is `simple`, with `{timestamp}` the \
         moment in UTC as `YYYY-MM-DD hh:mm:ss`, `{LEVEL}` the level's name in \
         upper case and `{message}` the message, and then, when the line has \
         any fields, a space and the JSON object of them, `requestId` and the \
         trace's among them. THE BUS LOG (EVENT-BUS.md § Wire format: the bus \
         log), switched on by XYNOLOG_BUS_LOG, writes to stderr one line for \
         each frame its process sends or receives: `line`, with `{op}` one of \
         `ops` and `{channel}` the frame's channel, or `content` for an upload \
         or a read of bytes; then each of `parts` there is one of, with the \
         first `characters` of it; then a space and the payload, as \
         definitions/tables/bus/log_cases.ml says it is shown. A line's trace \
         is the one its frame or request travels in: for what is sent (an \
         emit, an upload, a read), the trace the traceparent it is sent with \
         names; for a frame received, the trace it is delivered in \
         (EVENT-BUS.md § Trace context on a relayed frame). A line of what \
         travels in no trace has no trace part. A frame received on a \
         connection a handoff retired, which is read for lingerMs after the \
         new one opens (contract/TRANSPORT-HTTP.md § Abort discipline), is \
         written once as any received frame is, and then once more as \
         `LINGER`: `line`, with `{channel}` the frame's channel, then a space \
         and `lingerNote`, and nothing else. THE SUPERVISOR writes `line` each \
         time it starts the service, with `{time}` the moment in UTC as \
         `YYYY-MM-DDThh:mm:ssZ`, `{name}` SUPERVISE_NAME and `{count}` the \
         rapid failures so far, to the file SUPERVISE_EVENTS names; a service \
         counts each line of that file that holds `counted` as one of its \
         lives.";
      logger =
        {
          services = [ Archivist; Dispatcher; Gateway ];
          json =
            {
              first = [ "level"; "message" ];
              request_id = "requestId";
              trace = [ "trace_id"; "span_id" ];
              last = "timestamp";
            };
          simple = "{timestamp} [{LEVEL}] {message}";
        };
      bus =
        {
          line = "[bus {op}] {channel}";
          parts =
            [
              {
                part = "the frame's scope";
                text = " scope={scope}";
                characters = None;
              };
              {
                part = "the frame's correlationId";
                text = " cid={correlationId}";
                characters = Some 8;
              };
              {
                part = "the trace the frame or request travels in";
                text = " trace={traceId}";
                characters = Some 8;
              };
            ];
          ops = [ Emit; Recv; Sse; Put; Get; Linger ];
          linger_note = "delivered on superseded connection";
        };
      supervisor =
        {
          line =
            "[supervise {time}] starting {name} (rapid failures so far: \
             {count})";
          counted = "starting {name}";
        };
    }
