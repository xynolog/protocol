(* What each variable specs/src/service-environment/variables.json lists for
   the Smelter changes, seen from outside (SMELTER.md § Environment). Each
   case starts the world's Smelter again with the environment it is about,
   exporting to a receiver of its own, and has it settle one text: what the
   record delivers it, and the decision it signals on smelt:settled. Its
   service account and its token for the index are boot.ml's; where it
   exports, how often and how soon are telemetry.ml's. *)

open Xynolog_conformance
open Support

(* The world's Smelter, started again with [env] beside its own (a variable
   with a value is set, one with none left unset), once it has settled a
   text recorded for the case. It is stopped before its receiver is closed:
   an export that finds no receiver is tried again, and holds the next case
   up. *)
let with_env (w : W.t) env run =
  let otlp = Otlp.start () in
  Fun.protect ~finally:(fun () ->
      stopped w;
      Otlp.close otlp)
  @@ fun () ->
  stopped w;
  W.start w
    ~launch:
      {
        w.base with
        env =
          w.base.env
          @ List.filter_map
              (fun (name, value) -> Option.map (fun v -> (name, v)) value)
              (env otlp);
      };
  let id = W.created w "A Smelter reads its environment.\n" plain in
  ignore (W.settled w id : Yojson.Safe.t);
  run otlp

let endpoint (otlp : Otlp.t) =
  ("OTEL_EXPORTER_OTLP_ENDPOINT", Some otlp.endpoint)

(* Whether a line of the Smelter's output holds [text]. *)
let in_output (w : W.t) text = List.exists (mentions text) (W.output w)
let started_metric () = Protocol.metric_name "xynolog.process.start_time"

let exports_nothing (otlp : Otlp.t) =
  Check.equal "the spans it exported" (`Int 0)
    (`Int (Dynarray.length otlp.spans));
  Check.equal "the metrics it exported" (`List []) (metric_names otlp)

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
               List.assoc_opt "service.name" (signal_span otlp).resource
             with
            | Some (Otlp.Text name) -> str name
            | _ -> `Null)))
    [
      (None, Protocol.default_service_name Smelter);
      (Some "conformance-renamed", "conformance-renamed");
    ]

let no_exporter (w : W.t) =
  with_env w
    (fun _ ->
      [
        ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
        ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
      ])
    (fun otlp ->
      Run.sleep 2.0;
      exports_nothing otlp;
      Check.equal "the spans and metrics it wrote" (`List [])
        (strs
           (List.filter
              (fun line ->
                mentions (signalled ()) line
                || mentions (started_metric ()) line)
              (W.output w))))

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
      exports_nothing otlp)

let console_spans (w : W.t) =
  with_env w
    (fun _ ->
      [
        ("OTEL_CONSOLE_EXPORTER", Some "true");
        ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
      ])
    (fun _ ->
      Run.eventually
        (Printf.sprintf "the span %s in the output" (signalled ()))
        10.0
        (fun () -> if in_output w (signalled ()) then Some () else None))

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
      ignore (signal_span otlp : Otlp.span);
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
            let line = Telemetry.bus_line "EMIT" "smelt:settled" in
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
  Telemetry.with_supervisor_events ~name:"smelter" ~lives:3 @@ fun events ->
  with_env w
    (fun otlp ->
      [
        endpoint otlp;
        ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
        ("SUPERVISE_EVENTS", Some events);
        ("SUPERVISE_NAME", Some "smelter");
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
    [ ("SUPERVISE_EVENTS", Some events); ("SUPERVISE_NAME", Some "smelter") ]

let tests implementations =
  in_world implementations "environment"
    ~category:[ "the Smelter's environment" ]
    [
      Case.case
        "OTEL_SERVICE_NAME names the service its spans are exported under; \
         xynolog-smelter when unset"
        service_name;
      Case.case
        "without OTEL_EXPORTER_OTLP_ENDPOINT or OTEL_CONSOLE_EXPORTER, exports \
         nothing and writes no span or metric"
        no_exporter;
      Case.case
        "OTEL_SDK_DISABLED=true exports nothing, though an endpoint is set"
        sdk_disabled;
      Case.case
        "OTEL_CONSOLE_EXPORTER=true, with no endpoint, writes its spans to the \
         Smelter's output"
        console_spans;
      Case.case
        "OTEL_METRICS_EXPORTER=console writes metrics to the output, and spans \
         still reach the endpoint"
        console_metrics;
      Case.case
        "XYNOLOG_BUS_LOG writes a line for each frame the Smelter sends; \
         unset, it writes none"
        bus_log;
      Case.case
        "SUPERVISE_EVENTS and SUPERVISE_NAME report xynolog.process.restarts: \
         the lives the supervisor recorded, less one; without either, the \
         metric does not exist"
        supervised;
    ]
