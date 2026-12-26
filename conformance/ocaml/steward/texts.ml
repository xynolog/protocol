(* What the Steward asks for (STEWARD.md § The rules, § What it does about what
   is lacking): the text of each resource of the record that lacks one, once,
   for whoever is behind it; and which job it waits for instead. *)

open Xynolog_conformance
open Support
open Case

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
  D.logged w [ "A job asked for by a rule"; id ];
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
  D.complete worker ref ~result:added;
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

(* The person's job waits for the text's, which comes as nobody asks again. *)
let for_a_mark_job w =
  let pdf = D.recorded w (D.person w "owner") in
  ignore (asked w pdf : Yojson.Safe.t);
  let _, job_id = to_be_marked w pdf in
  let marker = D.worker w "marker" in
  declined "a claim for the job that waits"
    (D.claim marker [ D.marks "highlighting" ]);
  let worker, ref = taken w pdf in
  D.text_added w pdf;
  D.complete worker ref ~result:added;
  ignore (D.woken w job_id : Bus_stream.frame);
  Check.equal "the job claimed" (str job_id)
    (str (D.id_of (D.claimed marker [ D.marks "highlighting" ])))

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

(* The worker that has it may never end it, so nothing waits for it from the
   moment a stop is asked for, and no event of the record tells of that. *)
let not_for_one_asked_to_stop w =
  let pdf, id = a_persons w in
  D.tell w (Record_standin.unarchived pdf);
  let held = D.claimed (D.worker w "reader") [ texts ] in
  Check.equal "the job claimed" (str id) (str (D.id_of held));
  only w pdf [ id ];
  Check.that "the request to stop is accepted"
    (D.cancelled (D.cancel_request (D.person w "other") (named id)));
  ignore (asked w pdf : Yojson.Safe.t);
  only w pdf [ id; D.rules_job pdf ]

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

let tests implementations =
  with_steward implementations "the rule for texts"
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
          "asks for the text that somebody's mark job then waits for, which is \
           handed out once the text is there"
          for_a_mark_job;
        case
          "waits for a job for the text that somebody asked for, and asks once \
           that has left none"
          waits_for_a_persons;
        case
          "asks as soon as a worker is asked to stop the job for the text that \
           somebody asked for"
          not_for_one_asked_to_stop;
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
      ])
