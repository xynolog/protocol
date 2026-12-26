(* What a job needs of its resource before a worker is handed it (JOBS.md §
   What a job needs): a mark job, its resource's text. A case says what the
   record holds, asks for the job once, and reads what becomes of it. *)

open Xynolog_conformance
open Support
open Case

let marks = D.marks "highlighting"
let texts = D.texts "application/pdf"

(* A person's mark job on [resource]: who asked, and its id. *)
let on w (resource : Record_standin.resource) =
  let asker = D.person w "asker" in
  ( asker,
    ask_to_mark ~resource_id:resource.id asker [ motivation "highlighting" ] )

let takes w job_id =
  let worker = D.worker w "marker" in
  let job = D.claimed worker [ marks ] in
  Check.equal "the job claimed" (str job_id) (str (D.id_of job));
  (worker, D.ref_of job)

(* [job_id] is given to a worker that claims it, who is woken for it. *)
let handed_out w job_id =
  ignore (D.woken w job_id : Bus_stream.frame);
  let worker, ref = takes w job_id in
  D.complete worker ref

(* [job_id] waits, as a pending job no worker is woken for or given. *)
let kept_back w asker job_id =
  D.settle ();
  is_job "the job kept back" "pending" (D.status_of asker job_id);
  Check.equal "the times workers were woken for it" (`Int 0)
    (`Int (List.length (D.wake_ups w job_id)));
  declined "a claim for the jobs like it"
    (D.claim (D.worker w "marker") [ marks ]);
  logged w [ "A job kept back"; job_id ]

(* The dispatcher ends [job_id] with the error [name]. *)
let ended ?(fill = []) w asker job_id name =
  let row = D.error_row name in
  let error = str (Protocol.fill_template row.error fill) in
  let failure_class =
    str
      (Xynolog_protocol.Tables.Dispatcher_messages.failure_class_value
         row.failure_class)
  in
  let job = D.until_status asker job_id "the job to be ended" "failed" in
  is_job "the job that was ended" "failed" job;
  Check.matching "its end"
    [ ("error", error); ("failureClass", failure_class) ]
    job;
  lacks "a job no worker had" job [ "startedAt" ];
  concluded w job_id
    [
      ("outcome", str "failed");
      ("requester", str asker.D.did);
      ("error", error);
      ("failureClass", failure_class);
      ("willRetry", `Bool false);
    ];
  lacks "its conclusion" (D.concluded w job_id).payload [ "attempt" ];
  Check.equal "the job announced" job
    (D.announced w job_id "as it ended" (fun j -> D.status_word j = "failed"));
  Check.equal "the times workers were woken for it" (`Int 0)
    (`Int (List.length (D.wake_ups w job_id)))

(* A worker takes the job for [resource]'s text that the rule asked for. *)
let text_taken w resource =
  let id = D.rules_job resource in
  ignore (D.woken w id : Bus_stream.frame);
  let worker = D.worker w "reader" in
  let job = D.claimed worker [ texts ] in
  Check.equal "the job claimed" (str id) (str (D.id_of job));
  (worker, D.ref_of job)

(* ── What goes to a worker ─────────────────────────────────────────── *)

let at_once what make =
  case (Printf.sprintf "hands out a mark job on %s" what) (fun w ->
      let _, job_id = on w (make w (D.person w "owner")) in
      handed_out w job_id)

let handed_out_at_once =
  [
    at_once "a PDF that has a text of its bytes, or a decline" (fun w owner ->
        D.recorded w owner ~has_text:true);
    at_once "a file that is its own text" (fun w owner ->
        D.recorded w owner ~media_type:"text/markdown");
    at_once "a file that has no text, for its worker to say so" (fun w owner ->
        D.recorded w owner ~media_type:"image/png");
  ]

let no_such_resource w =
  handed_out w (ask_to_mark (D.person w "asker") [ motivation "highlighting" ])

let needs_nothing w =
  let owner = D.person w "owner" in
  let pdf = D.recorded w owner in
  let job_id = D.created owner "yield" (D.generation pdf.id) in
  ignore (D.woken w job_id : Bus_stream.frame);
  let job = D.claimed (D.worker w "generator") [ D.yields ] in
  Check.equal "the job claimed" (str job_id) (str (D.id_of job))

(* ── What is kept back, and let go ─────────────────────────────────── *)

let let_go_by_the_text w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  let worker, ref = text_taken w pdf in
  kept_back w asker job_id;
  D.text_added w pdf;
  (* The clock's next tick is a minute away. *)
  handed_out w job_id;
  logged w [ "A job let go"; job_id ];
  D.complete worker ref ~result:(`Assoc [ ("anchoredText", str "added") ])

let let_go_by_the_end w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  let worker, ref = text_taken w pdf in
  D.text_added w pdf ~told:false;
  kept_back w asker job_id;
  D.complete worker ref ~result:(`Assoc [ ("anchoredText", str "added") ]);
  handed_out w job_id

let let_go_by_a_person w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  D.text_added w pdf;
  handed_out w job_id

let asked_for_with_the_text w =
  let owner = D.person w "owner" in
  let pdf = D.recorded w owner ~archived:true in
  let text = D.created ~resource_id:pdf.id owner "yield" (D.text_of pdf) in
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  let worker = D.worker w "reader" in
  let held = D.claimed worker [ texts ] in
  Check.equal "the job claimed" (str text) (str (D.id_of held));
  D.text_added w pdf;
  handed_out w job_id

let other_bytes = Record_standin.sha256 "other bytes"

(* The PDF is given new bytes while a worker reads those before: whatever that
   job then comes to, the mark job waits for the text of the new ones. *)
let not_by_earlier_bytes finish w =
  let pdf = D.recorded w (D.person w "owner") in
  let before = pdf.display.checksum in
  let asker, job_id = on w pdf in
  let worker, ref = text_taken w pdf in
  D.tell w (Record_standin.updated pdf other_bytes);
  ignore (D.woken w (D.rules_job pdf) : Bus_stream.frame);
  finish w pdf before worker ref;
  kept_back w asker job_id;
  D.text_added w pdf;
  handed_out w job_id

let a_late_text w pdf checksum worker ref =
  D.text_added w pdf ~checksum;
  D.complete worker ref ~result:(`Assoc [ ("anchoredText", str "added") ])

let a_failure _ _ _ worker ref =
  D.fail worker ref "the file is no PDF"
    ~extra:[ ("failureClass", str "deterministic") ]

(* The bytes that have a text come back while the job waits for that of the
   others. *)
let let_go_by_bytes_that_come_back w =
  let pdf = D.recorded w (D.person w "owner") ~has_text:true in
  let before = pdf.display.checksum in
  D.tell w (Record_standin.updated pdf other_bytes);
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  D.tell w (Record_standin.updated pdf before);
  handed_out w job_id

let cancelled w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request asker (named job_id)));
  is_job "the job" "cancelled" (D.status_of asker job_id)

let outlasts_a_restart w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  D.restart_dispatcher w;
  kept_back w asker job_id;
  D.text_added w pdf;
  handed_out w job_id

let put_back w =
  let pdf = D.recorded w (D.person w "owner") ~has_text:true in
  let asker, job_id = on w pdf in
  ignore (D.woken w job_id : Bus_stream.frame);
  let worker, ref = takes w job_id in
  D.tell w (Record_standin.updated pdf other_bytes);
  D.fail worker ref "it has no anchored text yet";
  ignore
    (D.until_status asker job_id "the job to be put back" "pending"
      : Yojson.Safe.t);
  D.settle ();
  Check.equal "the times workers were woken for it" (`Int 1)
    (`Int (List.length (D.wake_ups w job_id)));
  declined "a claim for the jobs like it" (D.claim worker [ marks ]);
  D.text_added w pdf;
  ignore (D.woken ~n:2 w job_id : Bus_stream.frame);
  ignore (takes w job_id : D.client * D.job_ref)

(* The dispatcher reads the resource, which has no text; the text is added, and
   the job that made it ends; and only then does it have what it read. *)
let read_too_early w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  let worker, ref = text_taken w pdf in
  kept_back w asker job_id;
  D.answering_late w pdf (fun until_read ->
      D.tell w (Record_standin.unarchived pdf);
      until_read ();
      D.text_added w pdf ~told:false;
      D.complete worker ref ~result:(`Assoc [ ("anchoredText", str "added") ]);
      ignore
        (D.until_status asker ref.job_id "the text's job to have completed"
           "complete"
          : Yojson.Safe.t));
  handed_out w job_id

(* ── While it reads the record ─────────────────────────────────────── *)

(* The Archivist does not answer what it was asked of a resource, all the while
   the case goes on. *)
let beside_a_look w =
  let owner = D.person w "owner" and worker = D.worker w "generator" in
  let pdf = D.recorded w owner ~told:false in
  D.answering_late w pdf (fun until_read ->
      let asker, job_id = on w pdf in
      until_read ();
      let started = Run.now () in
      let other = D.created owner "yield" (D.generation (D.resource_id ())) in
      let held = D.claimed worker [ D.yields ] in
      Check.equal "the job claimed" (str other) (str (D.id_of held));
      D.fail worker (D.ref_of held) "the model refused";
      ignore
        (D.until_status owner other "the job to fail" "failed" : Yojson.Safe.t);
      is_job "the job kept back" "pending" (D.status_of asker job_id);
      Check.that "the cancellation is answered true"
        (D.cancelled (D.cancel_request asker (named job_id)));
      let took = Run.now () -. started in
      Check.that
        (Printf.sprintf "all that took %g s, not under 5" took)
        (took < 5.0))

let asks_nobody_again w =
  let reads () =
    List.fold_left
      (fun sum channel -> sum + D.reads w channel)
      0
      Record_standin.[ resource_read; resources_read; events_read ]
  in
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  let before = reads () in
  D.settle ~seconds:(5.0 *. D.timing w "tickMs") ();
  Check.equal "what it asked of the record in five ticks" (`Int 0)
    (`Int (reads () - before));
  D.text_added w pdf;
  handed_out w job_id

(* ── What ends ─────────────────────────────────────────────────────── *)

let text_failed w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  let worker, ref = text_taken w pdf in
  D.fail worker ref "the file is no PDF"
    ~extra:[ ("failureClass", str "deterministic") ];
  let fill = [ ("jobId", ref.job_id); ("error", "the file is no PDF") ] in
  ended w asker job_id "text-failed" ~fill;
  (* And so does one that is asked for later. *)
  let asker, later = on w pdf in
  ended w asker later "text-failed" ~fill

let text_cancelled w =
  let owner = D.person w "owner" in
  let pdf = D.recorded w owner in
  let asker, job_id = on w pdf in
  let text = D.rules_job pdf in
  ignore (D.woken w text : Bus_stream.frame);
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request owner (named text)));
  ended w asker job_id "text-cancelled" ~fill:[ ("jobId", text) ]

let text_not_left w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  let worker, ref = text_taken w pdf in
  D.complete worker ref
    ~result:(`Assoc [ ("anchoredText", str "content-unrecorded") ]);
  ended w asker job_id "text-not-left" ~fill:[ ("jobId", ref.job_id) ]

let archived w =
  let pdf = D.recorded w (D.person w "owner") ~archived:true in
  let asker, job_id = on w pdf in
  ended w asker job_id "text-archived"

(* ── While the Archivist is away ───────────────────────────────────── *)

let archivist_away w =
  D.stop_browser w;
  let owner = D.person w "owner" in
  let markdown = D.recorded w owner ~media_type:"text/markdown" ~told:false in
  let asker, job_id = on w markdown in
  kept_back w asker job_id;
  (* A job that needs nothing is handed out all the same. *)
  let other = D.created owner "yield" (D.generation (D.resource_id ())) in
  let job = D.claimed (D.worker w "generator") [ D.yields ] in
  Check.equal "the job claimed" (str other) (str (D.id_of job));
  D.start_browser w D.vocabulary;
  handed_out w job_id

let away_at_the_start w =
  let pdf = D.recorded w (D.person w "owner") in
  let asker, job_id = on w pdf in
  kept_back w asker job_id;
  D.stop_browser w;
  D.restart_dispatcher w;
  kept_back w asker job_id;
  D.text_added w pdf ~told:false;
  D.start_browser w D.vocabulary;
  handed_out w job_id

let tests implementations =
  with_dispatcher implementations "what a job needs"
    (handed_out_at_once
    @ [
        case
          "hands out a mark job on a resource the record does not have, for \
           its worker to say so"
          no_such_resource;
        case
          "hands out a job that yields a resource from a PDF that has no text"
          needs_nothing;
        case
          "keeps a mark job back until its resource's text is added, and then \
           wakes a worker for it at once"
          let_go_by_the_text;
        case
          "lets the job go when the one that made the text ends, where nobody \
           told of the text"
          let_go_by_the_end;
        case "lets the job go for a text that no job made" let_go_by_a_person;
        case
          "keeps a mark job on an archived PDF back while somebody's job for \
           its text is open"
          asked_for_with_the_text;
        case
          "keeps the job back for the text of new bytes, though one of those \
           before comes late"
          (not_by_earlier_bytes a_late_text);
        case
          "keeps the job back for the text of new bytes, though the job for \
           those before fails"
          (not_by_earlier_bytes a_failure);
        case "lets the job go when bytes that have a text come back"
          let_go_by_bytes_that_come_back;
        case "cancels a job that is kept back as any pending one" cancelled;
        case "keeps the job back after a restart too" outlasts_a_restart;
        case
          "keeps a job back that was put back, where its resource has other \
           bytes since"
          put_back;
        case
          "ends the job where the one that was to make the text failed for \
           good, with its error, and one that is asked for later"
          text_failed;
        case
          "ends no job by what it read of the resource before the text was \
           added"
          read_too_early;
        case
          "ends the job where the one that was to make the text was cancelled"
          text_cancelled;
        case
          "ends the job where the one that was to make the text completed and \
           left none"
          text_not_left;
        case "ends a job on an archived PDF that has no text" archived;
        case
          "admits, hands out, ends and cancels jobs while it waits for what it \
           asked of a resource"
          beside_a_look;
      ])
  @ with_dispatcher implementations
      ~timing:[ ("tickMs", 500) ]
      "what a job needs, at each tick"
      [
        case
          "asks nothing of the record again, tick after tick, while a job is \
           kept back"
          asks_nobody_again;
        case
          "keeps every mark job back while it cannot read the resource, hands \
           out the others, and goes on when the Archivist is back"
          archivist_away;
        case "keeps a job back that waited when it started" away_at_the_start;
      ]
