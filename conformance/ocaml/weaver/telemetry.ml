(* The telemetry a Weaver exports (WEAVER.md § Telemetry): everything
   definitions/tables/service_telemetry/telemetry.ml lists for it, and the rows
   of definitions/tables/sdk_telemetry/telemetry.ml it names there, exported
   over OTLP to the endpoint the standard OpenTelemetry environment names; and
   nothing else. *)

open Xynolog_conformance
open Support

(* One case, and judged before the Weaver is stopped: everything it
   exported for its traffic, held to the table in both directions. The
   world's Weaver was started with no endpoint, and exports nothing. This
   one is told where to export, and how often. *)
let exports_exactly_the_table (w : W.t) =
  with_env w (fun otlp ->
      [
        endpoint otlp;
        ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
        ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
      ])
  @@ fun otlp ->
  let span = signal_span otlp in
  Check.that "the span is exported under the Weaver's name"
    (List.assoc_opt "service.name" span.resource
    = Some (Otlp.Text (Protocol.default_service_name Weaver)));
  match Telemetry.outside_the_table otlp Weaver (Some w.kb.world.kb.did) with
  | [] -> ()
  | unlisted ->
      failwith (String.concat "\n" (unlisted @ [ Telemetry.received otlp ]))

let tests implementations =
  in_world implementations "telemetry"
    ~category:[ "what a Weaver exports" ]
    [
      Case.case
        "exports, under the Weaver's name, exactly the telemetry the spec \
         lists: every row it can, and nothing else"
        exports_exactly_the_table;
    ]
