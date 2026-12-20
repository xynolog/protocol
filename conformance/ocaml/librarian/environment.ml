(* What each variable definitions/tables/service_environment/variables.ml
   lists for the Librarian changes, seen from outside (LIBRARIAN.md
   § Environment). Each case starts the world's Librarian again with the
   environment it is about, exporting to a receiver of its own, and asks it
   what refers to a resource nobody made: the request it receives, and the
   failure it sends. Its service account and the secrets its document names
   are boot.ml's; where it exports, how often and how soon are
   telemetry.ml's. *)

open Xynolog_conformance
open Support

(* Whether a line of the Librarian's output holds [text]. *)
let in_output (w : W.t) text = List.exists (mentions text) (W.output w)
let started_metric () = Protocol.metric_name "xynolog.process.start_time"

let service_name (w : W.t) =
  List.iter
    (fun (name, expected) ->
      with_env w
        (fun otlp ->
          [
            endpoint otlp;
            ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
            ("OTEL_SERVICE_NAME", name);
          ])
        (fun otlp ->
          Check.equal "the service its span is exported under" (str expected)
            (match
               List.assoc_opt "service.name" (answer_span otlp).resource
             with
            | Some (Otlp.Text name) -> str name
            | _ -> `Null)))
    [
      (None, Protocol.default_service_name Librarian);
      (Some "conformance-renamed", "conformance-renamed");
    ]

(* An exporter told of no endpoint sends to OTLP/HTTP's default one. A
   receiver listens there from before the Librarian starts, and is judged once it
   has stopped, so what it sends as it stops is judged too. *)
let no_exporter (w : W.t) =
  let default = Otlp.at_default () in
  Fun.protect ~finally:(fun () -> Otlp.close default) @@ fun () ->
  with_env w
    (fun _ ->
      [
        ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
        ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
      ])
    (fun _ ->
      Run.sleep 2.0;
      Check.equal "the spans and metrics it wrote" (`List [])
        (strs
           (List.filter
              (fun line ->
                mentions (answered_span ()) line
                || mentions (started_metric ()) line)
              (W.output w))));
  Telemetry.nothing_received "the receiver at the default endpoint" default

let sdk_disabled (w : W.t) =
  with_env w
    (fun otlp ->
      [
        endpoint otlp;
        ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
        ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
        ("OTEL_SDK_DISABLED", Some "true");
      ])
    (fun otlp ->
      Run.sleep 2.0;
      Telemetry.nothing_received "the receiver it was told of" otlp)

let console_spans (w : W.t) =
  with_env w
    (fun _ ->
      [
        ("OTEL_CONSOLE_EXPORTER", Some "true");
        ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
      ])
    (fun _ ->
      Run.eventually
        (Printf.sprintf "the span %s in the output" (answered_span ()))
        10.0
        (fun () -> if in_output w (answered_span ()) then Some () else None))

let console_metrics (w : W.t) =
  with_env w
    (fun otlp ->
      [
        endpoint otlp;
        ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
        ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
        ("OTEL_METRICS_EXPORTER", Some "console");
      ])
    (fun otlp ->
      ignore (answer_span otlp : Otlp.span);
      Run.eventually
        (started_metric () ^ " in the output")
        10.0
        (fun () -> if in_output w (started_metric ()) then Some () else None);
      Check.equal "the metrics the receiver got" (`List []) (metric_names otlp))

let bus_log (w : W.t) =
  List.iter
    (fun on ->
      with_env w
        (fun _ -> [ ("XYNOLOG_BUS_LOG", if on then Some "1" else None) ])
        (fun _ ->
          if on then
            let line = Telemetry.bus_line "EMIT" answered_on in
            Run.eventually (Printf.sprintf "a %s line" line) 5.0 (fun () ->
                if in_output w line then Some () else None)
          else (
            Run.sleep 0.5;
            Check.equal "the bus log's lines" (`List [])
              (strs
                 (List.filter
                    (mentions (Telemetry.bus_line_start ()))
                    (W.output w))))))
    [ false; true ]

let supervised (w : W.t) =
  let restarts = Protocol.metric_name "xynolog.process.restarts" in
  Telemetry.with_supervisor_events ~name:"librarian" ~lives:3 @@ fun events ->
  with_env w
    (fun otlp ->
      [
        endpoint otlp;
        ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
        ("SUPERVISE_EVENTS", Some events);
        ("SUPERVISE_NAME", Some "librarian");
      ])
    (fun otlp ->
      let values =
        Run.eventually restarts 10.0 (fun () ->
            Option.bind (Otlp.metric otlp restarts) (fun m ->
                if Dynarray.length m.values > 0 then Some m.values else None))
      in
      Check.equal "the restarts last reported" (`Float 2.0)
        (`Float (Dynarray.get_last values)));
  (* With one of the two and not the other, the metric does not exist. *)
  List.iter
    (fun half ->
      with_env w
        (fun otlp ->
          [ endpoint otlp; ("OTEL_METRIC_EXPORT_INTERVAL", Some "500"); half ])
        (fun otlp ->
          (* Two exports of what it does report, and the restarts in
             neither. *)
          Run.eventually "two metric exports" 10.0 (fun () ->
              match Otlp.metric otlp (started_metric ()) with
              | Some m when Dynarray.length m.values >= 2 -> Some ()
              | _ -> None);
          Check.that "it reports no restarts"
            (Option.is_none (Otlp.metric otlp restarts))))
    [ ("SUPERVISE_EVENTS", Some events); ("SUPERVISE_NAME", Some "librarian") ]

let tests implementations =
  let world = world_of "environment" implementations in
  List.map
    (fun (name, body) ->
      Testo.create ~category:[ "the Librarian's environment" ]
        ~max_duration:120.0 name (fun () -> W.end_case world body))
    [
      ( "OTEL_SERVICE_NAME names the service its spans are exported under; \
         xynolog-librarian when unset",
        service_name );
      ( "without OTEL_EXPORTER_OTLP_ENDPOINT or OTEL_CONSOLE_EXPORTER, exports \
         nothing and writes no span or metric",
        no_exporter );
      ( "OTEL_SDK_DISABLED=true exports nothing, though an endpoint is set",
        sdk_disabled );
      ( "OTEL_CONSOLE_EXPORTER=true, with no endpoint, writes its spans to the \
         Librarian's output",
        console_spans );
      ( "OTEL_METRICS_EXPORTER=console writes metrics to the output, and spans \
         still reach the endpoint",
        console_metrics );
      ( "XYNOLOG_BUS_LOG writes a line for each frame the Librarian sends; \
         unset, it writes none",
        bus_log );
      ( "SUPERVISE_EVENTS and SUPERVISE_NAME report xynolog.process.restarts: \
         the lives the supervisor recorded, less one; without either, the \
         metric does not exist",
        supervised );
    ]
