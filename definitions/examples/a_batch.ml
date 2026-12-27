(* The steps of the corpus by which a worker commits a batch of annotations for
   the job it holds, job-1. *)

open Xynolog_protocol.Corpus.Case
open A_worker

let annotation n : json =
  `Assoc
    [
      ("@context", `String "http://www.w3.org/ns/anno.jsonld");
      ("type", `String "Annotation");
      ("id", `String (Printf.sprintf "ann-%d" n));
      ("motivation", `String "highlighting");
      ( "target",
        `Assoc
          [
            ("source", resource);
            ( "selector",
              `Assoc
                [
                  ("type", `String "TextQuoteSelector");
                  ( "exact",
                    `String (Printf.sprintf "the words of annotation %d" n) );
                ] );
          ] );
      ("created", `String "2026-01-01T00:00:00.000Z");
    ]

let batch =
  [
    ("resourceId", resource);
    ("annotations", `List [ annotation 1; annotation 2 ]);
  ]

let job = held 1 ~revision:2

(* The worker holds job-1. *)
let begins ?traced () = starts () @ takes ?traced "c1" job

(* Its code commits the batch, under the name [commit]. *)
let commits ?(also = []) () = driven ~as_:"commit" "commit" (batch @ also)

(* The [n]th request the batch is sent in, each a request of its own. *)
let sends ?status ?(also = []) n =
  let correlation = Printf.sprintf "m%d" n in
  match
    sent ?status ~anew:(n > 1) ~correlation "mark:commit"
      (batch @ named job @ also)
  with
  | Wire wire ->
      let key = Printf.sprintf "key%d" n in
      Wire
        {
          wire with
          headers =
            Some
              [ ("Idempotency-Key", if n > 1 then fresh key else variable key) ];
        }
  | step -> step

let saved =
  [
    ( "response",
      `Assoc
        [
          ("persisted", `Int 2);
          ("annotationIds", `List [ `String "ann-1"; `String "ann-2" ]);
        ] );
  ]

let acknowledged n =
  emitted ~correlation:(Printf.sprintf "m%d" n) "mark:commit-ok" saved

(* An acknowledgement as the gateway would not have taken it, put on the stream
   by itself. *)
let carried ?(beside = []) n payload =
  Backend
    {
      backend = Carry;
      with_ =
        Some
          [
            ( "frame",
              `Assoc
                ([
                   ("channel", `String "mark:commit-ok");
                   ("correlationId", variable (Printf.sprintf "m%d" n));
                   ("payload", `Assoc payload);
                 ]
                @ beside) );
          ];
      turned_away = None;
    }

let refused ?code ?(says = "the record could not append") n =
  A_worker.refused ?code ~correlation:(Printf.sprintf "m%d" n)
    "mark:commit-failed" says

let nobody_records n =
  refused n ~code:"peer-unavailable" ~says:"nobody records annotations"

let is_established = settles "commit" ~returns:`Null

(* What the worker does then: its job is done, or it failed for that. *)
let goes_on ?also () =
  completes ?also job ~after:(done_ 1 ~revision:3) ~next:"c2"
  @ [ nothing_waits "c2"; quiet 200 ]

let gives_up ?(error = "the batch was not saved") () =
  finishes job Failed
    [ ("error", `String error) ]
    ~after:
      (waiting 1 ~revision:3 ~retries:1
         ~last:(A_job.over ~holder:asker ~error 1))
    ~next:"c2"
  @ [ nothing_waits "c2"; quiet 200 ]

let case name ~about ?(source = "Committing annotations") ?telemetry ?timing
    ?listening steps =
  A_worker.case name ~about ~source ?telemetry ?timing ~commits:true
    ~listening:("mark:commit" :: Option.value listening ~default:[])
    steps
