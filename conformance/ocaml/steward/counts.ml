(* What the Steward counts (STEWARD.md § What it logs, and counts): its gauge,
   by each rule and each outcome, exported over OTLP to the endpoint the
   standard OpenTelemetry environment names. *)

open Xynolog_conformance
open Support

type shared = { w : D.t; otlp : Otlp.t }

let make (implementations : Implementations.t) () =
  let otlp = Otlp.start () in
  let w =
    D.start ~gateway:implementations.gateway ~command:implementations.dispatcher
      ~env:
        [
          (* Read when the world starts, after the receiver is listening. *)
          ("OTEL_EXPORTER_OTLP_ENDPOINT", otlp.endpoint);
          ("OTEL_METRIC_EXPORT_INTERVAL", "500");
        ]
      ()
  in
  { w; otlp }

let close { w; otlp } =
  D.close w;
  Otlp.close otlp

(* Wait until the gauge says of the rule's outcomes what [expected] does. *)
let counted otlp expected =
  let name = Protocol.metric_name "xynolog.steward.resources" in
  let number outcome =
    Option.bind (Otlp.metric otlp name) (fun (metric : Otlp.metric) ->
        Hashtbl.find_opt metric.latest
          [
            ("job.rule", Otlp.Text (Rule_jobs.name ()));
            ("job.rule.outcome", Otlp.Text outcome);
          ])
  in
  Run.eventually
    (name ^ " to be "
    ^ String.concat ", "
        (List.map
           (fun (outcome, count) -> Printf.sprintf "%g of %s" count outcome)
           expected))
    10.0
    (fun () ->
      if
        List.for_all
          (fun (outcome, count) -> number outcome = Some count)
          expected
      then Some ()
      else None)

let by_outcome { w; otlp } =
  counted otlp [ ("waits", 0.0); ("later", 0.0); ("gives-up", 0.0) ];
  let owner = D.person w "owner" in
  let ask () =
    let pdf = D.recorded w owner in
    ignore (asked w pdf : Yojson.Safe.t);
    D.rules_job pdf
  in
  fails_for_good w (ask ());
  for _ = 1 to 2 do
    Check.that "the cancellation is answered true"
      (D.cancelled (D.cancel_request owner (named (ask ()))))
  done;
  for _ = 1 to 3 do
    ignore (ask () : string)
  done;
  counted otlp [ ("waits", 3.0); ("later", 1.0); ("gives-up", 2.0) ]

let tests implementations =
  let made =
    Suite.world "steward/what the Steward counts" ~make:(make implementations)
      ~close
  in
  [
    Case.test
      ~category:[ "what the Steward counts" ]
      (Case.case
         "xynolog.steward.resources says of a rule how many resources it waits \
          for, asks for later, and has given up on, and 0 where there is none"
         by_outcome)
      (fun () ->
        let shared = made () in
        ended shared.w (fun () -> by_outcome shared));
  ]
