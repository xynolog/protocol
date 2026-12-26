(* Jobs in the record (ARCHIVIST.md § Attribution, § Vocabulary, profiles and
   jobs): the lifecycle the dispatcher and a worker report, and the ends the
   dispatcher concludes itself, recorded in the resource's stream, and a
   worker's writes attributed to whoever the job was assigned for. *)

open Xynolog_conformance
open Support
open Case

let text = "A worker reads this and marks it up.\n"
let whole ?extra = whole ?extra text

let completed_as verb event =
  of_type "job:completed" event
  && Check.at event [ "payload"; "jobType" ] = str verb

let to_work_on w (owner : A.client) =
  A.created w owner.did
    [
      ("name", "Worked on");
      ("storageUri", Printf.sprintf "file://jobs/%s.md" (Fresh.uuid ()));
    ]
    text

(* What a job does, as its assignment and its start say it: its type, and what a
   yield job yields. *)
let marks = [ ("jobType", str "mark") ]
let yields what = [ ("jobType", str "yield"); ("yields", str what) ]

(* The job [job_id] on [id] assigned to [worker] for [requester], as the
   dispatcher records a claim: the first, or, for a retry, one more. *)
let assign ?(does = marks) w (worker : A.client) (requester : A.client) id
    job_id =
  let assignments () =
    List.length
      (List.filter (of_type "job:assigned") (A.stored w (Resource id)))
  in
  let before = assignments () in
  A.emit (A.sidecar w "dispatcher") "job:assign"
    (`Assoc
       (does
       @ [
           ("jobId", str job_id);
           ("resourceId", str id);
           ("holder", str worker.did);
           ("requester", str requester.did);
         ]));
  Run.eventually "the assignment to be recorded" 10.0 (fun () ->
      if assignments () > before then Some () else None)

(* A resource, and a job on it assigned to [worker] for [requester]. *)
let assigned ?does w worker requester =
  let id = to_work_on w requester in
  let job_id = Fresh.job_id () in
  assign ?does w worker requester id job_id;
  (id, job_id)

(* An upload as [worker], holding its roles, as the gateway sends one on. *)
let upload w (worker : A.client) fields content =
  A.upload w ~roles:(Protocol.worker_roles ()) worker.did fields content

let job_frame id job_id job_type members =
  `Assoc
    ([
       ("resourceId", str id); ("jobId", str job_id); ("jobType", str job_type);
     ]
    @ members)

(* What [worker] says as it starts the job [job_id] on [id]. *)
let start (worker : A.client) ?(does = marks) id job_id =
  A.emit worker "job:start"
    (`Assoc (does @ [ ("resourceId", str id); ("jobId", str job_id) ]))

(* Who a worker's write on a job for [requester] is attributed to. *)
let attributed (requester : A.client) (worker : A.client) =
  attributed (person requester.did) (software worker.did)

(* The first event of a type in a resource's stream, once it is there. *)
let recorded_event w id what kind =
  recorded w (Resource id) what (of_type kind);
  List.find (of_type kind) (A.stored w (Resource id))

let marks_added w id =
  List.filter (of_type "mark:added") (A.stored w (Resource id))

let lifecycle w =
  let worker = A.worker w "lifecycle" in
  let requester = A.person w "requester" in
  let id, job_id = assigned w worker requester in
  let follower = A.person ~scopes:[ id ] w "follower" in
  (* Each is recorded before the next is sent: the channels are not ordered
     against each other. *)
  start worker id job_id;
  recorded w (Resource id) "the start" (of_type "job:started");
  A.emit worker "job:fail"
    (job_frame id job_id "mark"
       [
         ("error", str "the model was unavailable");
         ("attempt", `Int 1);
         ("failureClass", str "transient");
         ("willRetry", `Bool true);
       ]);
  recorded w (Resource id) "the failure" (of_type "job:failed");
  let result =
    `Assoc [ ("found", `Int 2); ("persisted", `Int 1); ("errors", `Int 1) ]
  in
  A.emit worker "job:complete"
    (job_frame id job_id "mark" [ ("attempt", `Int 2); ("result", result) ]);
  recorded w (Resource id) "the completion" (of_type "job:completed");
  let events = List.tl (A.stored w (Resource id)) in
  Check.equal "the events"
    (numbered_as
       [
         ("job:assigned", 2);
         ("job:started", 3);
         ("job:failed", 4);
         ("job:completed", 5);
       ])
    (numbered_events events);
  let event n = List.nth events n in
  Check.like "the assignment"
    (`Assoc
       [
         ( "payload",
           `Assoc
             [
               ("jobId", str job_id);
               ("jobType", str "mark");
               ("resourceId", str id);
               ("holder", str worker.did);
               ("requester", str requester.did);
             ] );
       ])
    (event 0);
  let by_worker payload =
    `Assoc [ ("userId", str worker.did); ("payload", `Assoc payload) ]
  in
  Check.like "the start"
    (by_worker [ ("jobId", str job_id); ("jobType", str "mark") ])
    (event 1);
  Check.like "the failure"
    (by_worker
       [
         ("jobId", str job_id);
         ("error", str "the model was unavailable");
         ("attempt", `Int 1);
         ("failureClass", str "transient");
         ("willRetry", `Bool true);
       ])
    (event 2);
  Check.like "the completion"
    (by_worker
       [ ("jobId", str job_id); ("attempt", `Int 2); ("result", result) ])
    (event 3);
  (* Each is published to the resource's scope. *)
  let completed, frame =
    scoped_fact follower "the scoped completion" "job:completed" id
  in
  Check.equal "the scoped completion's sequence number" (`Int 5)
    (Check.at frame.payload [ "metadata"; "sequenceNumber" ]);
  Check.equal "the scoped completion's id"
    (str (persisted_id frame))
    (match completed.id with Some i -> str i | None -> `Null);
  (* The view counts them and is otherwise unchanged. *)
  Check.like "the view"
    (`Assoc
       [
         ("lastSequence", `Int 5);
         ( "annotations",
           `Assoc [ ("version", `Int 5); ("annotations", `List []) ] );
         ("resource", `Assoc [ ("archived", `Bool false) ]);
       ])
    (view w id)

(* Frames of one channel are recorded in the order they arrive. *)
let conclusions w =
  let dispatcher = A.sidecar w "dispatcher" in
  let worker = A.worker w "concluded" in
  let requester = A.person w "requester" in
  let canceller = A.person w "canceller" in
  let id, cancelled = assigned w worker requester in
  let follower = A.person ~scopes:[ id ] w "follower" in
  let swept = Fresh.job_id () and unasked = Fresh.job_id () in
  A.emit dispatcher "job:conclude"
    (job_frame id cancelled "mark"
       [
         ("outcome", str "cancelled");
         ("requester", str requester.did);
         ("cancelledBy", str canceller.did);
       ]);
  A.emit dispatcher "job:conclude"
    (job_frame id unasked "mark"
       [ ("outcome", str "cancelled"); ("requester", str requester.did) ]);
  let failure =
    [
      ("attempt", `Int 1);
      ("error", str "the worker went silent");
      ("failureClass", str "transient");
      ("willRetry", `Bool false);
    ]
  in
  A.emit dispatcher "job:conclude"
    (job_frame id swept "yield"
       ([ ("outcome", str "failed"); ("requester", str requester.did) ]
       @ failure));
  recorded w (Resource id) "the sweep's failure" (of_type "job:failed");
  let events = List.tl (A.stored w (Resource id)) in
  Check.equal "the events"
    (numbered_as
       [
         ("job:assigned", 2);
         ("job:cancelled", 3);
         ("job:cancelled", 4);
         ("job:failed", 5);
       ])
    (numbered_events events);
  let by_dispatcher what payload event =
    Check.equal ("who recorded " ^ what) (str dispatcher.did)
      (Check.at event [ "userId" ]);
    Check.equal what (`Assoc payload) (Check.at event [ "payload" ])
  in
  by_dispatcher "the cancellation"
    [
      ("jobId", str cancelled);
      ("jobType", str "mark");
      ("requester", str requester.did);
      ("cancelledBy", str canceller.did);
    ]
    (List.nth events 1);
  by_dispatcher "the cancellation nobody is known to have asked for"
    [
      ("jobId", str unasked);
      ("jobType", str "mark");
      ("requester", str requester.did);
    ]
    (List.nth events 2);
  by_dispatcher "the failure"
    ([ ("jobId", str swept); ("jobType", str "yield") ] @ failure)
    (List.nth events 3);
  ignore
    (scoped_fact follower "the scoped cancellation" "job:cancelled" id
      : Bus_stream.message * Bus_stream.frame)

(* What the dispatcher says beyond a claim and a worker's failure (JOBS.md §
   What the dispatcher asks for itself, § What a job needs): that a rule asked
   for a job, and that one ended which no worker had. *)
let by_a_rule w =
  let dispatcher = A.sidecar w "dispatcher" in
  let worker = A.worker w "ruled" in
  let requester = A.person w "requester" in
  let id = to_work_on w requester in
  let ruled = Fresh.job_id () and kept_back = Fresh.job_id () in
  let rule = ("rule", str (Rule_jobs.name ())) in
  assign ~does:(rule :: yields "anchored-text") w worker requester id ruled;
  A.emit dispatcher "job:conclude"
    (job_frame id ruled "yield"
       [ ("outcome", str "cancelled"); ("requester", str requester.did); rule ]);
  let failure =
    [
      ("error", str "the resource has no text");
      ("failureClass", str "deterministic");
      ("willRetry", `Bool false);
    ]
  in
  A.emit dispatcher "job:conclude"
    (job_frame id kept_back "mark"
       ([ ("outcome", str "failed"); ("requester", str requester.did) ]
       @ failure));
  recorded w (Resource id) "the end of a job no worker had"
    (of_type "job:failed");
  Check.equal "what is recorded of each"
    (`List
       [
         `Assoc
           ([
              ("jobId", str ruled);
              ("resourceId", str id);
              ("holder", str worker.did);
              ("requester", str requester.did);
              rule;
            ]
           @ yields "anchored-text");
         `Assoc
           [
             ("jobId", str ruled);
             ("jobType", str "yield");
             ("requester", str requester.did);
             rule;
           ];
         `Assoc ([ ("jobId", str kept_back); ("jobType", str "mark") ] @ failure);
       ])
    (`List
       (List.map
          (fun event -> Check.at event [ "payload" ])
          (List.tl (A.stored w (Resource id)))))

let counts = `Assoc [ ("found", `Int 2); ("persisted", `Int 2) ]

let made =
  `Assoc
    [
      ("resourceId", str "res-made");
      ("resourceName", str "Made");
      ("truncated", `Bool false);
      ("citations", `Int 12);
      ("citationsDropped", `Int 1);
    ]

let text_added = `Assoc [ ("anchoredText", str "added") ]

(* A completion as the record holds it. *)
let completion job_id verb result =
  `Assoc [ ("jobId", str job_id); ("jobType", str verb); ("result", result) ]

let completions w id =
  `List
    (List.map
       (fun e -> Check.at e [ "payload" ])
       (List.filter (of_type "job:completed") (A.stored w (Resource id))))

(* Frames of one channel are recorded in the order they arrive, so once the
   job's own completion is stored, the one sent before it has been handled. *)
let of_another logs (does, own, other_verb, others) w =
  let verb = Yojson.Safe.Util.to_string (List.assoc "jobType" does) in
  let worker = A.worker w "of-another" in
  let requester = A.person w "requester" in
  let id, job_id = assigned ~does w worker requester in
  start worker ~does id job_id;
  recorded w (Resource id) "the start" (of_type "job:started");
  A.emit worker "job:complete"
    (job_frame id job_id other_verb [ ("result", others) ]);
  A.emit worker "job:complete" (job_frame id job_id verb [ ("result", own) ]);
  recorded w (Resource id) "the job's own completion" (completed_as verb);
  Check.equal "the completions"
    (`List [ completion job_id verb own ])
    (completions w id);
  (* It says so, in the words the dispatcher says it in. Its log reaches
     this suite by a pipe, which can trail what it has already stored. *)
  let message = (logged logs).message in
  let said () =
    List.filter
      (fun line ->
        Re.execp (Re.compile (Re.str message)) line
        && Re.execp (Re.compile (Re.str job_id)) line)
      (A.output w)
  in
  Run.eventually "the Archivist to say so" 10.0 (fun () ->
      if said () <> [] then Some () else None);
  Check.equal "the lines saying so" (`Int 1) (`Int (List.length (said ())))

(* What workers of earlier releases say, beside what the schemas name, of how
   their commits were established. *)
let old_evidence w =
  let worker = A.worker w "older" in
  let requester = A.person w "requester" in
  let id, job_id = assigned w worker requester in
  let durability = ("durability", str "probe-confirmed") in
  A.emit worker "job:fail"
    (job_frame id job_id "mark"
       [ ("error", str "the model was unavailable"); durability ]);
  let failed = recorded_event w id "the failure" "job:failed" in
  A.emit worker "job:complete"
    (job_frame id job_id "mark" [ ("result", counts); durability ]);
  let completed = recorded_event w id "the completion" "job:completed" in
  Check.equal "the failure"
    (`Assoc
       [
         ("jobId", str job_id);
         ("jobType", str "mark");
         ("error", str "the model was unavailable");
       ])
    (Check.at failed [ "payload" ]);
  Check.equal "the completion"
    (completion job_id "mark" counts)
    (Check.at completed [ "payload" ])

(* A decline is a result of either kind of yield job, and so is no result. *)
let declined_by_either w =
  let worker = A.worker w "declined" in
  let requester = A.person w "requester" in
  let result =
    `Assoc [ ("declined", `Bool true); ("reason", str "encrypted") ]
  in
  let id, job_id = assigned ~does:(yields "anchored-text") w worker requester in
  A.emit worker "job:complete"
    (job_frame id job_id "yield" [ ("result", result) ]);
  recorded w (Resource id) "the completion" (completed_as "yield");
  Check.equal "the completions"
    (`List [ completion job_id "yield" result ])
    (completions w id)

let unassigned_start w =
  let worker = A.worker w "unassigned" in
  let requester = A.person w "requester" in
  let id =
    A.created w requester.did
      [
        ("name", "Worked on");
        ("storageUri", Printf.sprintf "file://jobs/%s.md" (Fresh.uuid ()));
      ]
      text
  in
  let job_id = Fresh.job_id () in
  start worker id job_id;
  recorded w (Resource id) "the start" (of_type "job:started");
  A.emit worker "job:complete"
    (job_frame id job_id "yield" [ ("result", made) ]);
  A.emit worker "job:complete"
    (job_frame id job_id "mark" [ ("result", counts) ]);
  recorded w (Resource id) "the job's own completion" (completed_as "mark");
  Check.equal "the completions' verbs"
    (`List [ str "mark" ])
    (`List
       (List.map
          (fun e -> Check.at e [ "payload"; "jobType" ])
          (List.filter (of_type "job:completed") (A.stored w (Resource id)))))

let unheard_of w =
  let worker = A.worker w "unheard-of" in
  let requester = A.person w "requester" in
  (* Another job of the other verb is recorded on the same resource: it says
     nothing of this one. *)
  let id, _ = assigned ~does:marks w worker requester in
  let job_id = Fresh.job_id () in
  A.emit worker "job:complete"
    (job_frame id job_id "yield" [ ("result", made) ]);
  recorded w (Resource id) "the completion" (of_type "job:completed");
  Check.equal "the completions"
    (`List [ completion job_id "yield" made ])
    (completions w id)

let annotations_attributed w =
  let worker = A.worker w "annotator" in
  let requester = A.person w "requester" in
  let id, job_id = assigned w worker requester in
  let batch = [ whole id "worker"; whole id "marks" ] in
  (* Who the worker is, the record says of its DID; which model it asked, the
     worker says, and the record keeps the two apart. *)
  let instrument =
    made_with "gemma2:27b" ~settings:[ ("temperature", `Int 0) ]
  in
  Check.equal "the commit"
    (`Assoc [ ("persisted", `Int 2); ("annotationIds", ids batch) ])
    (A.ask worker "mark:commit"
       (said_with instrument (commit ~job_id id batch)));
  let recorded = marks_added w id in
  Check.equal "the annotations recorded" (`Int 2) (`Int (List.length recorded));
  List.iter
    (fun event ->
      Check.matching "the event"
        [ ("userId", str worker.did); ("instrument", instrument) ]
        event;
      Check.matching "the annotation"
        (attributed requester worker)
        (Check.at event [ "payload"; "annotation" ]))
    recorded

(* The agent [did] as one might describe itself: its name and what it runs,
   beside who it is. *)
let described did =
  match software did with
  | `Assoc members ->
      `Assoc
        (members
        @ [
            ("name", str "A worker");
            ("provider", str "ollama");
            ("model", str "gemma2:27b");
          ])
  | other -> failwith (Check.shown other ^ " is no agent")

let refused_writes w =
  let worker = A.worker w "refused" in
  let other = A.worker w "another" in
  let requester = A.person w "requester" in
  let id, job_id = assigned w worker requester in
  let before = List.length (A.stored w (Resource id)) in
  let refusal = refusal ~channel:"mark:commit" in
  Check.equal "the refusal of a write citing no job"
    (str (refusal "uncited-worker" []))
    (str (A.refused worker "mark:commit" (commit id [ whole id "worker" ])));
  let unassigned = Fresh.job_id () in
  Check.equal "the refusal of a write citing a job never assigned"
    (str
       (refusal "unassigned-job" [ ("jobId", unassigned); ("resourceId", id) ]))
    (str
       (A.refused worker "mark:commit"
          (commit ~job_id:unassigned id [ whole id "worker" ])));
  Check.equal "the refusal of a write citing a job another holds"
    (str
       (refusal "not-the-holder"
          [ ("jobId", job_id); ("holder", worker.did); ("writer", other.did) ]))
    (str
       (A.refused other "mark:commit" (commit ~job_id id [ whole id "worker" ])));
  (* It may not say who made an annotation, though it is who did. *)
  let named = whole id "worker" ~extra:[ ("generator", software worker.did) ] in
  Check.equal "the refusal of an annotation that names its maker"
    (str
       (refusal "annotation-with-provenance"
          [ ("member", "generator"); ("annotationId", id_of named) ]))
    (str (A.refused worker "mark:commit" (commit ~job_id id [ named ])));
  Check.equal "the stream's length" (`Int before)
    (`Int (List.length (A.stored w (Resource id))))

let generated_attributed w =
  let worker = A.worker w "writer" in
  let requester = A.person w "requester" in
  let id, job_id = assigned ~does:(yields "resource") w worker requester in
  let content = "Generated prose.\n" in
  let generated =
    A.recorded_id
      (upload w worker
         [
           ("name", "Generated");
           ( "storageUri",
             Printf.sprintf "file://jobs/generated-%s.md" (Fresh.uuid ()) );
           ("jobId", job_id);
           ("sourceResourceId", id);
           ("generationPrompt", "Write about it");
           (* Read past, as any field its schema does not name is. *)
           ("generator", Yojson.Safe.to_string (described worker.did));
         ]
         content)
  in
  let created = List.hd (A.stored w (Resource generated)) in
  Check.matching "the generated resource's record"
    [ ("type", str "yield:created"); ("userId", str worker.did) ]
    created;
  Check.matching "the record's payload"
    (("contentChecksum", str (A.sha256 content)) :: attributed requester worker)
    (Check.at created [ "payload" ]);
  let resource = Check.at (view w generated) [ "resource" ] in
  Check.matching "the generated resource"
    (List.remove_assoc "creator" (attributed requester worker))
    resource;
  (* Its record names the job, and the resource it was generated from, with
     no annotation named. *)
  Check.equal "the record's job" (str job_id)
    (Check.at created [ "payload"; "jobId" ]);
  Check.equal "the record's source"
    (`Assoc [ ("resourceId", str id) ])
    (Check.at created [ "payload"; "generatedFrom" ]);
  Check.like "the generated resource"
    (`Assoc [ ("wasDerivedFrom", str id) ])
    resource;
  (* Without the job, or without the resource the job was assigned on, a
     worker's upload is not recorded. *)
  let refusal = refusal ~channel:"yield:create" in
  holds_http_error "an upload citing no job" "upload-refused"
    [ ("refusal", refusal "uncited-worker" []) ]
    (upload w worker
       [
         ("name", "Uncited");
         ( "storageUri",
           Printf.sprintf "file://jobs/uncited-%s.md" (Fresh.uuid ()) );
       ]
       content);
  holds_http_error "an upload naming no source" "upload-refused"
    [ ("refusal", refusal "sourceless-create" []) ]
    (upload w worker
       [
         ("name", "Sourceless");
         ( "storageUri",
           Printf.sprintf "file://jobs/sourceless-%s.md" (Fresh.uuid ()) );
         ("jobId", job_id);
       ]
       content)

(* What [worker] makes under [job_id], generated from [id]: the new
   resource. *)
let made_under w worker ~name ~prefix id job_id =
  A.recorded_id
    (upload w worker
       [
         ("name", name);
         ( "storageUri",
           Printf.sprintf "file://jobs/%s-%s.md" prefix (Fresh.uuid ()) );
         ("jobId", job_id);
         ("sourceResourceId", id);
       ]
       text)

let annotations_on_made w =
  let worker = A.worker w "citer" in
  let requester = A.person w "requester" in
  let id, job_id = assigned ~does:(yields "resource") w worker requester in
  let generated = made_under w worker ~name:"Made" ~prefix:"made" id job_id in
  let batch = [ whole generated "worker"; whole generated "marks" ] in
  Check.equal "the commit"
    (`Assoc [ ("persisted", `Int 2); ("annotationIds", ids batch) ])
    (A.ask worker "mark:commit" (commit ~job_id generated batch));
  let recorded = marks_added w generated in
  Check.equal "the annotations recorded" (`Int 2) (`Int (List.length recorded));
  List.iter
    (fun event ->
      Check.equal "the event's userId" (str worker.did)
        (Check.at event [ "userId" ]);
      Check.matching "the annotation"
        (attributed requester worker)
        (Check.at event [ "payload"; "annotation" ]))
    recorded

(* ── The text a job gives a resource ─────────────────────────────────── *)

(* A PDF of [content], by [owner]: its id. *)
let a_pdf w (owner : A.client) content =
  A.created w owner.did
    [
      ("name", "To be read");
      ("format", "application/pdf");
      ("storageUri", Printf.sprintf "file://jobs/%s.pdf" (Fresh.uuid ()));
    ]
    content

(* What [worker] sends of the text it read from [content], under [job_id]. *)
let gives w (worker : A.client) ?job_id id content words =
  A.add w ~roles:(Protocol.worker_roles ()) worker.did id
    ((match job_id with Some job_id -> [ ("jobId", job_id) ] | None -> [])
    @ Page_anchored_text.stated (A.sha256 content))
    (Page_anchored_text.saying words)

(* The last text added to [id] was added by [worker], for [job_id]. *)
let given_for w (worker : A.client) id job_id =
  match
    List.rev
      (List.filter
         (of_type "yield:representation-added")
         (A.stored w (Resource id)))
  with
  | event :: _ ->
      Check.like "the event that adds it"
        (`Assoc
           [
             ("userId", str worker.did);
             ("payload", `Assoc [ ("jobId", str job_id) ]);
           ])
        event
  | [] -> failwith (id ^ " was given no text")

let text_given w =
  let worker = A.worker w "reader" in
  let requester = A.person w "requester" in
  let content = "%PDF-1.7 to be read" in
  let id = a_pdf w requester content in
  let job_id = Fresh.job_id () in
  assign ~does:(yields "anchored-text") w worker requester id job_id;
  Check.equal "the answer's status" (`Int 200)
    (`Int (gives w worker ~job_id id content "What it says").status);
  given_for w worker id job_id

let text_of_what_it_made w =
  let worker = A.worker w "writer-and-reader" in
  let requester = A.person w "requester" in
  let source, job_id = assigned ~does:(yields "resource") w worker requester in
  let content = "%PDF-1.7 made by the job" in
  let id =
    A.recorded_id
      (upload w worker
         [
           ("name", "Made");
           ("format", "application/pdf");
           ("storageUri", Printf.sprintf "file://jobs/%s.pdf" (Fresh.uuid ()));
           ("jobId", job_id);
           ("sourceResourceId", source);
         ]
         content)
  in
  Check.equal "the answer's status" (`Int 200)
    (`Int (gives w worker ~job_id id content "What it says").status);
  given_for w worker id job_id

(* Refused before the Archivist says anything of the text the resource has: it
   has one here, which none of these names. *)
let text_refused w =
  let worker = A.worker w "refused-reader" in
  let other = A.worker w "another-reader" in
  let requester = A.person w "requester" in
  let content = "%PDF-1.7 with a text" in
  let id = a_pdf w requester content in
  ignore
    (A.add w requester.did id
       (Page_anchored_text.stated (A.sha256 content))
       (Page_anchored_text.saying "Typed out")
      : Call.reply);
  let job_id = Fresh.job_id () and marking = Fresh.job_id () in
  assign ~does:(yields "anchored-text") w worker requester id job_id;
  assign ~does:marks w worker requester id marking;
  let before = List.length (A.stored w (Resource id)) in
  let refused what name fill writer ?job_id () =
    holds_http_error what name fill
      (gives w writer ?job_id id content "What it says")
  in
  refused "one that cites no job" "representation-text-uncited" [] worker ();
  let unassigned = Fresh.job_id () in
  refused "one citing a job never assigned" "representation-text-unassigned"
    [ ("jobId", unassigned); ("resourceId", id) ]
    worker ~job_id:unassigned ();
  refused "one citing a job another holds" "representation-text-not-the-holder"
    [ ("jobId", job_id); ("holder", worker.did); ("writer", other.did) ]
    other ~job_id ();
  refused "one citing a mark job" "representation-text-of-another-job"
    [ ("jobId", marking) ]
    worker ~job_id:marking ();
  (* A job that yields a resource gives its text to the one it makes, and not
     to the one it is about. *)
  let source, writing = assigned ~does:(yields "resource") w worker requester in
  holds_http_error "one for the source of a job that yields a resource"
    "representation-text-of-another-job"
    [ ("jobId", writing) ]
    (gives w worker ~job_id:writing source text "What it says");
  Check.equal "the stream's length" (`Int before)
    (`Int (List.length (A.stored w (Resource id))))

let delete (c : A.client) id annotation_id =
  ignore
    (A.ask c "mark:delete"
       (`Assoc [ ("resourceId", str id); ("annotationId", str annotation_id) ])
      : Yojson.Safe.t)

(* [batch], committed by [worker] under [job_id], and answered as a whole. *)
let commits (worker : A.client) ~job_id id batch =
  Check.equal "the commit"
    (`Assoc
       [ ("persisted", `Int (List.length batch)); ("annotationIds", ids batch) ])
    (A.ask worker "mark:commit" (commit ~job_id id batch))

(* What the resource's stream says of annotations, in order: each added and
   each removed, by its id. *)
let added_and_removed w id =
  `List
    (List.filter_map
       (fun e ->
         if of_type "mark:added" e then
           Some
             (`List
                [ str "added"; Check.at e [ "payload"; "annotation"; "id" ] ])
         else if of_type "mark:removed" e then
           Some
             (`List [ str "removed"; Check.at e [ "payload"; "annotationId" ] ])
         else None)
       (A.stored w (Resource id)))

let added a = `List [ str "added"; str (id_of a) ]
let removed a = `List [ str "removed"; str (id_of a) ]

let holds w id annotations =
  Check.equal "the annotations it holds" (ids annotations)
    (ids (Check.list (view w id) [ "annotations"; "annotations" ]))

(* A batch sent again, and one a retry makes, which is assigned again. *)
let deleted_since w =
  let worker = A.worker w "again" in
  let requester = A.person w "requester" in
  let id, job_id = assigned w worker requester in
  let deleted = whole id "worker" and kept = whole id "marks" in
  commits worker ~job_id id [ deleted; kept ];
  delete requester id (id_of deleted);
  commits worker ~job_id id [ deleted; kept ];
  assign w worker requester id job_id;
  (* A removal of what was never there is no deletion of it. *)
  let late = whole id "reads" in
  delete requester id (id_of late);
  commits worker ~job_id id [ deleted; kept; late ];
  Check.equal "what its stream says"
    (`List
       [ added deleted; added kept; removed deleted; removed late; added late ])
    (added_and_removed w id);
  holds w id [ kept; late ]

let deleted_from_made w =
  let worker = A.worker w "again-on-made" in
  let requester = A.person w "requester" in
  let id, job_id = assigned ~does:(yields "resource") w worker requester in
  let generated = made_under w worker ~name:"Made" ~prefix:"made" id job_id in
  let deleted = whole generated "worker" and kept = whole generated "marks" in
  commits worker ~job_id generated [ deleted; kept ];
  delete requester generated (id_of deleted);
  commits worker ~job_id generated [ deleted; kept ];
  Check.equal "what its stream says"
    (`List [ added deleted; added kept; removed deleted ])
    (added_and_removed w generated);
  holds w generated [ kept ]

(* Neither annotation is the job's own: somebody recorded both before it. *)
let deleted_before w =
  let worker = A.worker w "afresh" in
  let requester = A.person w "requester" in
  (* Another job was assigned on it first: only this job's own assignment
     counts. *)
  let id, _ = assigned w worker requester in
  let before = whole id "worker" and since = whole id "marks" in
  let sent = [ before; since ] in
  ignore (A.ask requester "mark:commit" (commit id sent) : Yojson.Safe.t);
  delete requester id (id_of before);
  let job_id = Fresh.job_id () in
  assign w worker requester id job_id;
  (* Removed again, it was not there to be removed. *)
  delete requester id (id_of before);
  delete requester id (id_of since);
  commits worker ~job_id id sent;
  Check.equal "what its stream says"
    (`List
       [
         added before;
         added since;
         removed before;
         removed before;
         removed since;
         added before;
       ])
    (added_and_removed w id);
  holds w id [ before ];
  (* A commit that cites no job brings back what it names. *)
  ignore (A.ask requester "mark:commit" (commit id sent) : Yojson.Safe.t);
  holds w id [ before; since ]

let trespass w =
  let worker = A.worker w "trespasser" in
  let other = A.worker w "bystander" in
  let requester = A.person w "requester" in
  let id, job_id = assigned ~does:(yields "resource") w worker requester in
  let generated = made_under w worker ~name:"Made" ~prefix:"made" id job_id in
  let refusal = refusal ~channel:"mark:commit" in
  let unassigned resource =
    refusal "unassigned-job" [ ("jobId", job_id); ("resourceId", resource) ]
  in
  (* A resource the job has nothing to do with. *)
  let elsewhere =
    A.created w requester.did
      [
        ("name", "Elsewhere");
        ( "storageUri",
          Printf.sprintf "file://jobs/elsewhere-%s.md" (Fresh.uuid ()) );
      ]
      text
  in
  Check.equal "the refusal on a resource the job has nothing to do with"
    (str (unassigned elsewhere))
    (str
       (A.refused worker "mark:commit"
          (commit ~job_id elsewhere [ whole elsewhere "worker" ])));
  (* A resource the same worker made under another job. *)
  let second_id, second_job =
    assigned ~does:(yields "resource") w worker requester
  in
  let second_made =
    made_under w worker ~name:"Made by another job" ~prefix:"second" second_id
      second_job
  in
  Check.equal "the refusal on a resource another job made"
    (str (unassigned second_made))
    (str
       (A.refused worker "mark:commit"
          (commit ~job_id second_made [ whole second_made "worker" ])));
  (* The resource the job made, written on by another worker citing the
     job. *)
  Check.equal "the refusal of another writer on the resource the job made"
    (str
       (refusal "not-the-holder"
          [ ("jobId", job_id); ("holder", worker.did); ("writer", other.did) ]))
    (str
       (A.refused other "mark:commit"
          (commit ~job_id generated [ whole generated "worker" ])));
  List.iter
    (fun resource ->
      Check.equal
        ("the annotations recorded on " ^ resource)
        (`List [])
        (`List (marks_added w resource)))
    [ elsewhere; second_made; generated ]

let tests implementations =
  with_archivist implementations "a job, in the record"
    ([
       case "has its lifecycle recorded in its resource's stream" lifecycle;
       case
         "has the ends the dispatcher concludes itself recorded as the facts \
          they are: a cancellation as job:cancelled, the sweep's as job:failed"
         conclusions;
       case
         "has it recorded that a rule asked for a job, with its assignment and \
          its cancellation, and the end of one no worker had with no attempt"
         by_a_rule;
       case
         "is recorded as failed or completed when its worker states a member \
          no schema names, and that member is not"
         old_evidence;
     ]
    @ List.map
        (fun (what, does, own, other, others) ->
          case
            (Printf.sprintf
               "records no completion of another verb than the job's: %s, each \
                well formed for its own verb"
               what)
            (of_another "completion-of-another-verb" (does, own, other, others)))
        [
          ( "a mark job, and a yield job's completion",
            marks,
            counts,
            "yield",
            made );
          ( "a yield job, and a mark job's completion",
            yields "resource",
            made,
            "mark",
            counts );
        ]
    @ List.map
        (fun (what, does, own, others) ->
          case
            (Printf.sprintf
               "records no completion of another thing than the job yields: %s"
               what)
            (of_another "completion-of-another-yield"
               (does, own, "yield", others)))
        [
          ( "a job that yields a resource, and a text's completion",
            yields "resource",
            made,
            text_added );
          ( "a job that yields a text, and a resource's completion",
            yields "anchored-text",
            text_added,
            made );
        ]
    @ [
        case "records a decline of a job that yields a text" declined_by_either;
        case
          "learns a job's verb from its start when it recorded no assignment \
           of it"
          unassigned_start;
        case
          "records a completion of a job it has recorded nothing of, whichever \
           verb's it is: it refuses only what its own record shows is another \
           verb's"
          unheard_of;
        case
          "attributes a worker's annotations to whoever the job was assigned \
           for, with the worker as generator"
          annotations_attributed;
        case
          "refuses a worker's write that cites no job, a job never assigned or \
           a job another holds, and an annotation of its own that says who \
           made it"
          refused_writes;
        case
          "attributes a generated resource to whoever the generation was \
           assigned for"
          generated_attributed;
        case
          "attributes a worker's annotations on the resource its job made to \
           whoever the job was assigned for"
          annotations_on_made;
        case "is named by the event that adds the text it gives its resource"
          text_given;
        case "gives the resource it made its text" text_of_what_it_made;
        case
          "refuses a worker's text for no job, for one never assigned, one \
           another holds, and one that does not give this resource its text"
          text_refused;
        case
          "does not bring back what somebody deleted while it ran, when its \
           worker sends a batch again or is assigned it again"
          deleted_since;
        case
          "does not bring back what somebody deleted from the resource it made"
          deleted_from_made;
        case
          "records an annotation somebody deleted before it was assigned, and \
           none deleted since, whoever had made it"
          deleted_before;
        case
          "refuses a write citing a job on a resource it neither was assigned \
           on nor made, on one another job made, and from another writer on \
           one it made"
          trespass;
      ])
