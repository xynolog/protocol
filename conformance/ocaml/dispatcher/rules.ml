(* What the dispatcher asks for itself (JOBS.md § What the dispatcher asks for
   itself): the text of each resource of the record that lacks one, once, for
   whoever is behind it. A case says what the record holds, and reads what the
   queue then has. *)

open Xynolog_conformance
open Support
open Case

let texts = D.texts "application/pdf"
let day = 24 * 60 * 60

(* Wait for the [number]th job the rule asks for, for a text of [resource]: the
   job, as it is announced first. *)
let asked ?number ?timeout w resource =
  D.announced ?timeout w
    (D.rules_job ?number resource)
    "as asked for" (Fun.const true)

(* The jobs the queue has for [resource], by their ids. *)
let ids_for w resource =
  List.map
    (fun job -> str (D.id_of job))
    (D.jobs_of (D.person w "reader") resource)

(* Fail unless the queue comes to have the jobs [ids] for [resource], and no
   other once there has been time for it. *)
let only w resource ids =
  D.settle ~seconds:1.0 ();
  Check.equal
    ("the jobs for " ^ resource.Record_standin.id)
    (units (List.sort compare ids))
    (sorted (`List (ids_for w resource)))

(* A worker takes the job the rule asked for, and it is that one. *)
let taken ?number w resource =
  let worker = D.worker w "reader" in
  ignore (asked ?number w resource : Yojson.Safe.t);
  let job = D.claimed worker [ texts ] in
  Check.equal "the job claimed"
    (str (D.rules_job ?number resource))
    (str (D.id_of job));
  (worker, D.ref_of job)

(* ── What is asked for ─────────────────────────────────────────────── *)

let of_an_upload w =
  let owner = D.person w "owner" in
  let pdf = D.recorded w owner in
  let id = D.rules_job pdf in
  let job = asked w pdf in
  is_job "the job asked for" "pending" job;
  Check.matching "its metadata"
    [
      ("id", str id);
      ("type", str "yield");
      ("userId", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("retryCount", `Int 0);
      ("maxRetries", max_retries ~yields:"anchored-text" "yield");
    ]
    (Check.at job [ "metadata" ]);
  Check.equal "its params"
    (`Assoc
       [
         ("yields", str "anchored-text");
         ("mediaType", str "application/pdf");
         ("contentChecksum", str pdf.display.checksum);
         ("resourceId", str pdf.id);
       ])
    (Check.at job [ "params" ]);
  Check.matching "the wake-up"
    [ ("resourceId", str pdf.id); ("userId", str owner.did) ]
    (D.woken w id).payload;
  logged w [ "A job asked for by a rule"; id ];
  only w pdf [ id ];
  let _, ref = taken w pdf in
  Check.matching "the assignment"
    [
      ("requester", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("yields", str "anchored-text");
    ]
    (D.assigned w ref.job_id).payload

(* The record has a media type as it was given. The job's is the type alone,
   which is what a worker says it reads. *)
let of_a_type_with_parameters w =
  let pdf =
    D.recorded w (D.person w "owner") ~media_type:"Application/PDF; version=1.7"
  in
  Check.equal "the type it is for" (str "application/pdf")
    (Check.at (asked w pdf) [ "params"; "mediaType" ]);
  ignore (taken w pdf : D.client * D.job_ref)

let of_a_copy w =
  let copier = D.person w "copier" in
  let copy = D.recorded w copier ~copied_from:(D.resource_id ()) in
  Check.equal "whom the job is for" (str copier.did)
    (Check.at (asked w copy) [ "metadata"; "userId" ])

let back_from_the_archive w =
  let pdf = D.recorded w (D.person w "owner") ~archived:true in
  only w pdf [];
  D.tell w (Record_standin.unarchived pdf);
  ignore (asked w pdf : Yojson.Safe.t)

let not_for what (make : D.t -> D.client -> Record_standin.resource) =
  case (Printf.sprintf "asks for nothing for %s" what) (fun w ->
      only w (make w (D.person w "owner")) [])

let nothing_asked =
  [
    not_for "a PDF that has a text of its bytes, or a decline" (fun w owner ->
        D.recorded w owner ~has_text:true);
    not_for "an archived PDF" (fun w owner -> D.recorded w owner ~archived:true);
  ]
  @ List.map
      (fun (what, media_type) ->
        not_for what (fun w owner -> D.recorded w owner ~media_type))
      [
        ("a file that is its own text", "text/markdown");
        ("a picture", "image/png");
      ]

let other_bytes = Record_standin.sha256 "other bytes"

(* A job is asked for, of the bytes [pdf] has now, and names no text. *)
let asked_for_its_bytes w (pdf : Record_standin.resource) =
  let job = asked w pdf in
  Check.equal "the bytes it is for" (str pdf.display.checksum)
    (Check.at job [ "params"; "contentChecksum" ]);
  lacks "a job for new bytes" job [ "params"; "replaces" ]

let new_bytes w =
  let pdf = D.recorded w (D.person w "owner") in
  let before = pdf.display.checksum and first = D.rules_job pdf in
  let worker, ref = taken w pdf in
  D.text_added w pdf;
  D.complete worker ref ~result:(`Assoc [ ("anchoredText", str "added") ]);
  D.tell w (Record_standin.updated pdf other_bytes);
  let second = D.rules_job pdf in
  asked_for_its_bytes w pdf;
  (* The bytes that had a text come back, and it with them. *)
  D.tell w (Record_standin.updated pdf before);
  only w pdf [ first; second ]

(* A worker finds the display to have other bytes than those the job is for, and
   these come back before it has said so. *)
let bytes_come_back w =
  let pdf = D.recorded w (D.person w "owner") in
  let before = pdf.display.checksum and first = D.rules_job pdf in
  let worker, ref = taken w pdf in
  ignore
    (Record_standin.append pdf "job:started"
       [
         ("jobId", str ref.job_id);
         ("jobType", str "yield");
         ("yields", str "anchored-text");
       ]
      : Yojson.Safe.t);
  D.tell w (Record_standin.updated pdf other_bytes);
  asked_for_its_bytes w pdf;
  let others = D.rules_job pdf in
  D.tell w (Record_standin.updated pdf before);
  only w pdf [ first; others ];
  D.complete worker ref
    ~result:(`Assoc [ ("anchoredText", str "other-content") ]);
  let again = asked ~number:2 w pdf in
  Check.equal "the bytes it is for" (str before)
    (Check.at again [ "params"; "contentChecksum" ]);
  only w pdf [ first; others; D.rules_job ~number:2 pdf ]

let states_no_rule w =
  refused_at_door (D.person w "creator") "job:create"
    (`Assoc
       [
         ("jobType", str "yield");
         ("resourceId", str (D.resource_id ()));
         ("params", D.text_of_a_pdf ());
         ("rule", str (Rule_jobs.name ()));
       ])

let cancelled w =
  let owner = D.person w "owner" and other = D.person w "other" in
  let pdf = D.recorded w owner in
  let id = D.rules_job pdf in
  ignore (asked w pdf : Yojson.Safe.t);
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request other (named id)));
  concluded w id
    [
      ("outcome", str "cancelled");
      ("requester", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("cancelledBy", str other.did);
    ];
  D.tell w (Record_standin.archived pdf);
  D.tell w (Record_standin.unarchived pdf);
  only w pdf [ id ];
  logged w [ "A rule has given up"; id ]

(* ── Whom it waits for ─────────────────────────────────────────────── *)

(* A person has asked for the text of a PDF nobody was told of yet. *)
let a_persons w =
  let owner = D.person w "owner" in
  let pdf = D.recorded w owner ~told:false in
  let id = D.created ~resource_id:pdf.id owner "yield" (D.text_of pdf) in
  (pdf, id)

let waits_for_a_persons w =
  let pdf, id = a_persons w in
  D.tell w (Record_standin.unarchived pdf);
  only w pdf [ id ];
  (* It leaves none, so the rule has its turn. *)
  let worker = D.worker w "reader" in
  let held = D.claimed worker [ texts ] in
  D.fail worker (D.ref_of held) "no such page"
    ~extra:[ ("failureClass", str "deterministic") ];
  ignore (asked w pdf : Yojson.Safe.t)

(* It is given new bytes, and that job is for those it had. *)
let not_for_earlier_bytes w =
  let pdf, id = a_persons w in
  D.tell w (Record_standin.updated pdf other_bytes);
  asked_for_its_bytes w pdf;
  only w pdf [ id; D.rules_job pdf ]

(* A PDF that a running job has made, which gives it its text. *)
let made w =
  let r = D.running ~job:D.Yield w in
  (r, D.recorded w r.creator ~made_by:r.ref.job_id)

let waits_for_its_maker ~restarted w =
  let r, pdf = made w in
  if restarted then D.restart_dispatcher w;
  only w pdf [];
  D.text_added w pdf;
  D.complete r.worker r.ref;
  only w pdf []

let made_and_given_new_bytes w =
  let _, pdf = made w in
  only w pdf [];
  D.tell w (Record_standin.updated pdf other_bytes);
  asked_for_its_bytes w pdf

let after_its_maker finish w =
  let r, pdf = made w in
  only w pdf [];
  finish r;
  Check.equal "whom the job is for" (str r.creator.did)
    (Check.at (asked w pdf) [ "metadata"; "userId" ])

let made_elsewhere w =
  let pdf = D.recorded w (D.person w "owner") ~made_by:(Fresh.job_id ()) in
  ignore (asked w pdf : Yojson.Safe.t)

(* ── What became of what it asked for ──────────────────────────────── *)

(* A PDF whose log holds [events], each its type, how long ago it was and what
   it says, by the PDF; and which everyone is then told of. *)
let with_log w events =
  let owner = D.person w "owner" in
  let pdf =
    D.recorded w owner ~told:false ~created:(Record_standin.ago (30 * day))
  in
  List.iter
    (fun event ->
      let type_, ago, said = event pdf in
      ignore
        (Record_standin.append pdf type_ ~at:(Record_standin.ago ago) said
          : Yojson.Safe.t))
    events;
  D.tell w (Record_standin.unarchived pdf);
  pdf

(* An event of the rule's job [number] for the PDF's bytes. *)
let of_job number type_ ago said pdf =
  ( type_,
    ago,
    [ ("jobId", str (D.rules_job ~number pdf)); ("jobType", str "yield") ]
    @ said )

(* The PDF's bytes are given to it. *)
let given ago (pdf : Record_standin.resource) =
  ("yield:updated", ago, [ ("contentChecksum", str pdf.display.checksum) ])

let started number ago =
  of_job number "job:started" ago [ ("yields", str "anchored-text") ]

(* The job ended with [word] of the text, or with nothing said of it. *)
let completed ?word number ago =
  of_job number "job:completed" ago
    (match word with
    | Some word -> [ ("result", `Assoc [ ("anchoredText", str word) ]) ]
    | None -> [])

let assigned number ago =
  of_job number "job:assigned" ago
    [
      ("yields", str "anchored-text");
      ("resourceId", str "res-elsewhere");
      ("holder", str "did:web:record.example:agents:reader");
      ("requester", str "did:web:record.example:users:someone");
    ]

let failed ?failure_class number ago =
  of_job number "job:failed" ago
    ([ ("error", str "it broke"); ("willRetry", `Bool false) ]
    @
    match failure_class with
    | Some said -> [ ("failureClass", str said) ]
    | None -> [])

let not_again (what, events) =
  case
    (Printf.sprintf "does not ask again for the text of the same bytes %s" what)
    (fun w -> only w (with_log w events) [])

let given_up =
  let long_ago = 9 * day in
  [
    ( "once a job for it failed for good",
      [ assigned 1 long_ago; failed 1 long_ago ~failure_class:"deterministic" ]
    );
    ( "once the answer to a job for it was withheld",
      [ assigned 1 long_ago; failed 1 long_ago ~failure_class:"withheld" ] );
    ( "once a job for it completed and left none",
      [ assigned 1 long_ago; completed 1 long_ago ] );
    ( "once a job found the file to be another one, and no event has given it \
       these bytes since",
      [
        given (long_ago + 60);
        assigned 1 long_ago;
        started 1 long_ago;
        completed 1 long_ago ~word:"content-unrecorded";
      ] );
    ( "once a job for it was cancelled before a worker had it",
      [
        of_job 1 "job:cancelled" long_ago
          [ ("requester", str "did:web:record.example:users:someone") ];
      ] );
    ( "within a day of a failure for a passing reason",
      [ assigned 1 day; failed 1 (day - 60) ~failure_class:"transient" ] );
    ( "once three have failed for a passing reason",
      List.concat_map
        (fun number ->
          [
            assigned number long_ago;
            failed number long_ago ~failure_class:"transient";
          ])
        [ 1; 2; 3 ] );
  ]

let again (what, events, number) =
  case (Printf.sprintf "asks again, as number %d, %s" number what) (fun w ->
      let pdf = with_log w events in
      ignore (asked ~number w pdf : Yojson.Safe.t);
      only w pdf [ D.rules_job ~number pdf ])

let asked_again =
  [
    ( "a day after a failure for a passing reason",
      [ assigned 1 (2 * day); failed 1 (day + 60) ~failure_class:"transient" ],
      2 );
    ( "a day after a failure of no class",
      [ assigned 1 (2 * day); failed 1 (day + 60) ],
      2 );
    ( "at once where the file was another one when a worker looked, and an \
       event gave it these bytes after the job had started",
      [
        assigned 1 180;
        started 1 170;
        given 160;
        completed 1 150 ~word:"content-unrecorded";
      ],
      2 );
    ( "at once where a worker had a job the queue no longer has",
      [ assigned 1 60 ],
      2 );
    ( "where three jobs were lost so, which were no failures",
      [ assigned 1 180; assigned 2 120; assigned 3 60 ],
      4 );
  ]

let ends_as_a_job_does w =
  let pdf = D.recorded w (D.person w "owner") in
  let id = D.rules_job pdf in
  let worker, ref = taken w pdf in
  D.fail worker ref "the engine is busy"
    ~extra:[ ("failureClass", str "transient") ];
  ignore
    (D.until_status worker id "the job to be put back" "pending"
      : Yojson.Safe.t);
  (* Its own retry, and not another ask. *)
  let again = D.claimed worker [ texts ] in
  Check.equal "the job claimed again" (str id) (str (D.id_of again));
  D.fail worker (D.ref_of again) "the engine is busy"
    ~extra:[ ("failureClass", str "transient") ];
  ignore
    (D.until_status (D.person w "reader") id "the job to have failed" "failed"
      : Yojson.Safe.t);
  D.tell w (Record_standin.unarchived pdf);
  only w pdf [ id ]

(* ── What outlives the dispatcher, and what does not ───────────────── *)

let there_before w =
  let owner = D.person w "owner" in
  let pdfs = List.init 3 (fun _ -> D.recorded w owner ~told:false) in
  D.restart_dispatcher w;
  List.iter (fun pdf -> ignore (asked w pdf : Yojson.Safe.t)) pdfs

let more_than_a_page w =
  let owner = D.person w "owner" in
  let pdfs = List.init 230 (fun _ -> D.recorded w owner ~told:false) in
  D.restart_dispatcher w;
  List.iter (fun pdf -> ignore (asked ~timeout:60.0 w pdf : Yojson.Safe.t)) pdfs

let one_job_after_a_crash w =
  let pdf = D.recorded w (D.person w "owner") in
  ignore (asked w pdf : Yojson.Safe.t);
  D.crash_and_restart w;
  only w pdf [ D.rules_job pdf ]

let queue_lost_while_waiting w =
  let pdf = D.recorded w (D.person w "owner") in
  ignore (asked w pdf : Yojson.Safe.t);
  D.with_a_new_queue w;
  Run.eventually "the job to be asked for again" 10.0 (fun () ->
      if ids_for w pdf = [ str (D.rules_job pdf) ] then Some () else None)

let queue_lost_while_running w =
  let pdf = D.recorded w (D.person w "owner") in
  let worker, ref = taken w pdf in
  ignore
    (Record_standin.append pdf "job:assigned"
       [
         ("jobId", str ref.job_id);
         ("jobType", str "yield");
         ("yields", str "anchored-text");
         ("resourceId", str pdf.id);
         ("holder", str worker.did);
         ("requester", str pdf.creator);
         ("rule", str (Rule_jobs.name ()));
       ]
      : Yojson.Safe.t);
  D.with_a_new_queue w;
  ignore (asked ~number:2 w pdf : Yojson.Safe.t);
  only w pdf [ D.rules_job ~number:2 pdf ]

(* ── What it was never told ────────────────────────────────────────── *)

let found_by_the_clock w =
  let pdf = D.recorded w (D.person w "owner") ~told:false in
  ignore (asked w pdf : Yojson.Safe.t)

let archivist_away w =
  let owner = D.person w "owner" in
  D.stop_browser w;
  let pdf = D.recorded w owner in
  only w pdf [];
  D.start_browser w D.vocabulary;
  ignore (asked w pdf : Yojson.Safe.t)

(* ── The pause ─────────────────────────────────────────────────────── *)

(* A PDF whose job a worker takes and fails for a passing reason, until it has
   failed for good. *)
let broken w =
  let pdf = D.recorded w (D.person w "owner") in
  let id = D.rules_job pdf in
  ignore (asked w pdf : Yojson.Safe.t);
  let worker = D.worker w "reader" in
  let rec attempt left =
    let job = D.claimed worker [ texts ] in
    Check.equal "the job claimed" (str id) (str (D.id_of job));
    D.fail worker (D.ref_of job) "the engine is gone"
      ~extra:[ ("failureClass", str "transient") ];
    if left > 0 then (
      ignore
        (D.until_status worker id "the job to be put back" "pending"
          : Yojson.Safe.t);
      attempt (left - 1))
  in
  attempt
    (Yojson.Safe.Util.to_int (max_retries ~yields:"anchored-text" "yield"));
  ignore
    (D.until_status worker id "the job to have failed" "failed" : Yojson.Safe.t)

let failures_in_a_row () = (Rule_jobs.for_texts ()).pause_after_count

let pauses w =
  for _ = 1 to failures_in_a_row () do
    broken w
  done;
  let owner = D.person w "owner" and worker = D.worker w "reader" in
  let next = D.recorded w owner in
  ignore (asked w next : Yojson.Safe.t);
  D.settle ();
  declined "a claim while the rule pauses" (D.claim worker [ texts ]);
  logged w [ "A rule pauses"; Rule_jobs.name () ];
  Check.equal "the wake-ups for its job" (`Int 0)
    (`Int (List.length (D.wake_ups w (D.rules_job next))));
  let asked_for =
    D.created ~resource_id:(D.resource_id ()) owner "yield" (D.text_of_a_pdf ())
  in
  Check.equal "what a person asked for is handed out" (str asked_for)
    (str (D.id_of (D.claimed worker [ texts ])));
  (* So is a text of the rule's, once somebody's job waits for it. *)
  ignore
    (ask_to_mark ~resource_id:next.id owner [ motivation "highlighting" ]
      : string);
  ignore (D.woken w (D.rules_job next) : Bus_stream.frame);
  Check.equal "the text somebody's job waits for is handed out"
    (str (D.rules_job next))
    (str (D.id_of (D.claimed worker [ texts ])))

let begins_the_count_again w =
  for _ = 2 to failures_in_a_row () do
    broken w
  done;
  let read = D.recorded w (D.person w "owner") in
  let worker, ref = taken w read in
  D.text_added w read;
  D.complete worker ref ~result:(`Assoc [ ("anchoredText", str "added") ]);
  broken w;
  ignore (taken w (D.recorded w (D.person w "owner")) : D.client * D.job_ref)

let goes_on w =
  for _ = 1 to failures_in_a_row () do
    broken w
  done;
  let next = D.recorded w (D.person w "owner") in
  ignore (D.woken ~timeout:20.0 w (D.rules_job next) : Bus_stream.frame);
  logged w [ "A rule goes on"; Rule_jobs.name () ];
  ignore (taken w next : D.client * D.job_ref)

let tests implementations =
  with_dispatcher implementations "the rule for texts"
    ([
       case
         "asks for the text of a PDF somebody uploaded, once: for them, in the \
          rule's name, under the id of what it asks for, and its assignment \
          says so"
         of_an_upload;
       case
         "asks for the text of a PDF whose media type is recorded with a \
          parameter, and in capitals, as for any PDF's"
         of_a_type_with_parameters;
       case "asks for the text of a copy, for whoever made it" of_a_copy;
       case "asks for the text of a PDF that is back from the archive"
         back_from_the_archive;
     ]
    @ nothing_asked
    @ [
        case
          "asks for the text of new bytes, naming none it is to replace, and \
           for nothing when bytes that had a text come back"
          new_bytes;
        case
          "asks again for the text of bytes that come back once the job for it \
           has found other bytes in their place"
          bytes_come_back;
        case
          "is the one that says a rule asked: the gateway refuses a job:create \
           that states one"
          states_no_rule;
        case
          "concludes the cancellation of a rule's job with the rule, and does \
           not ask for the text again"
          cancelled;
        case
          "waits for a job for the text that somebody asked for, and asks once \
           that has left none"
          waits_for_a_persons;
        case
          "asks for the text of new bytes while somebody's job for the text of \
           those before is open"
          not_for_earlier_bytes;
        case
          "asks for the text of new bytes while the job that made the PDF is \
           running"
          made_and_given_new_bytes;
        case "leaves a PDF to the running job that made it"
          (waits_for_its_maker ~restarted:false);
        case
          "leaves a PDF to the running job that made it, after a restart as \
           well"
          (waits_for_its_maker ~restarted:true);
        case
          "asks as soon as the job that made a PDF has completed without \
           giving it a text"
          (after_its_maker (fun r -> D.complete r.worker r.ref));
        case
          "asks as soon as the job that made a PDF has failed without giving \
           it a text"
          (after_its_maker (fun r -> D.fail r.worker r.ref "it broke"));
        case "asks for the text of a PDF whose job the queue does not have"
          made_elsewhere;
      ]
    @ List.map not_again given_up
    @ List.map again asked_again
    @ [
        case
          "has a rule's job retried as any job, and does not ask again within \
           the day once it has failed"
          ends_as_a_job_does;
        case "asks at its start for what the record lacked before it"
          there_before;
        case "reads the whole list of resources, however many pages it has"
          more_than_a_page;
        case "asks for nothing twice when it is killed after it asked"
          one_job_after_a_crash;
        case
          "asks again under the same id when the queue is lost while the job \
           waits"
          queue_lost_while_waiting;
        case
          "asks again under the next number when the queue is lost while a \
           worker has the job"
          queue_lost_while_running;
      ])
  @ with_dispatcher implementations
      ~timing:[ ("retentionSweepMs", 1_000) ]
      "the rule's look at everything"
      [ case "finds by the clock what no event told it of" found_by_the_clock ]
  @ with_dispatcher implementations
      ~timing:[ ("tickMs", 500) ]
      "the rule while the Archivist is away"
      [
        case
          "asks for nothing on a guess, and goes on when the Archivist is back"
          archivist_away;
      ]
  @ with_dispatcher implementations "the rule's pause"
      [
        case
          "hands out none of a rule's jobs, and wakes nobody for one, after as \
           many failures in a row as the rule says; what a person asked for is \
           handed out, and so is a text that somebody's job waits for"
          pauses;
      ]
  @ with_dispatcher implementations "the rule's count of failures"
      [
        case "begins the count again when one of its jobs ends well"
          begins_the_count_again;
      ]
  @ with_dispatcher implementations
      ~timing:[ ("retentionSweepMs", 4_000) ]
      "the end of the rule's pause"
      [
        case
          "goes on with the next look at everything, and wakes workers for it"
          goes_on;
      ]
