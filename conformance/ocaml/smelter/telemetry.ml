(* The telemetry a Smelter exports (SMELTER.md § Telemetry): everything
   definitions/tables/service_telemetry/telemetry.ml lists for it, and the rows
   of definitions/tables/sdk_telemetry/telemetry.ml it names there, exported
   over OTLP to the endpoint the standard OpenTelemetry environment names; and
   nothing else. And what its gauge of the index says: the number of points the
   index holds. *)

open Xynolog_conformance
open Support

(* One case, and judged before the Smelter is stopped: everything it
   exported for its traffic, held to the table in both directions. The
   world's Smelter was started with no endpoint, and exports nothing. This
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
  Check.that "the span is exported under the Smelter's name"
    (List.assoc_opt "service.name" span.resource
    = Some (Otlp.Text "xynolog-smelter"));
  (match Telemetry.outside_the_table otlp Smelter (Some w.kb.world.kb.did) with
  | [] -> ()
  | unlisted ->
      failwith (String.concat "\n" (unlisted @ [ Telemetry.received otlp ])));
  (* The index holds the resource's points now. A reading is up to an export
     interval old, so the gauge is waited for. *)
  let size = Protocol.metric_name "xynolog.vector.index.size" in
  let held =
    Run.eventually "the gauge to say how many points the index holds" 15.0
      (fun () ->
        let points =
          Qdrant.count w.index "resources" + Qdrant.count w.index "annotations"
        in
        match Otlp.metric otlp size with
        | Some seen
          when Dynarray.length seen.values > 0
               && Dynarray.get_last seen.values = float_of_int points ->
            Some points
        | _ -> None)
  in
  Check.that "the index holds points" (held > 0)

let tests implementations =
  in_world implementations "telemetry"
    ~category:[ "what a Smelter exports" ]
    [
      Case.case
        "exports, under the Smelter's name, exactly the telemetry the spec \
         lists: every row it can, and nothing else"
        exports_exactly_the_table;
    ]
