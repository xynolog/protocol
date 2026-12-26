(* A job in the record (ARCHIVIST.md § Attribution, § A job): its events, which
   the dispatcher has appended to its resource's log, and what was made for it;
   what its holder writes for it while they hold it, recorded as asked for by
   whoever the job is for; and the writes for a job that are refused. *)

open Xynolog_conformance
open Support
open Case
module J = Job_log

let text = "A worker reads this and marks it up.\n"
let whole ?extra = whole ?extra text

let a_place extension =
  Printf.sprintf "file://jobs/%s.%s" (Fresh.uuid ()) extension

let to_work_on w (owner : A.client) =
  A.created w owner.did (fields "Worked on" (a_place "md")) text

let pdf = "application/pdf"

(* A PDF of [content], by [owner]: its id. *)
let a_pdf w (owner : A.client) content =
  A.created w owner.did
    (("format", pdf) :: fields "To be read" (a_place "pdf"))
    content

let dispatcher w = A.sidecar w "dispatcher"

(* A job for [requester] on a resource of its own, which nobody has taken. *)
let a_job ?does w (requester : A.client) =
  J.asked ?does (dispatcher w) ~requester:requester.did (to_work_on w requester)

(* The same, taken by [worker]: the job, and the attempt. *)
let held ?does w worker requester =
  let job = a_job ?does w requester in
  (job, J.taken job worker)

(* The events the log has of [job], in its order. *)
let events_of w (job : J.t) =
  List.filter
    (fun e ->
      String.starts_with ~prefix:"job:" (A.string_member "type" e)
      && Protocol.at e [ "payload"; "jobId" ] = Some (str job.id))
    (A.stored w (Resource job.resource_id))

(* ── What was made for a job, as an answer and an event say it ───────── *)

let annotations n = `Assoc [ ("annotations", `Int n) ]

let resource id name =
  `Assoc [ ("resourceId", str id); ("resourceName", str name) ]

let anchored_text bytes = `Assoc [ ("anchoredText", str (A.sha256 bytes)) ]

let made_is what expected answer =
  Check.equal (what ^ ": what was made") expected
    (match Protocol.at answer [ "made" ] with
    | Some made -> made
    | None -> `Null)

(* [job] stands so by the log: how many events it has, and what was made. *)
let stands what job n made =
  let answer = J.stands job in
  Check.equal (what ^ ": how many events") (`Int n) (`Int (J.count answer));
  made_is what made answer

(* ── A job's events ─────────────────────────────────────────────────── *)

let lifecycle w =
  let worker = A.worker w "lifecycle" in
  let requester = A.person w "requester" in
  let canceller = A.person w "canceller" in
  let job = a_job w requester in
  let id = job.resource_id in
  let follower = A.person ~scopes:[ id ] w "follower" in
  let of_attempt = J.of_attempt worker in
  let taken attempt =
    ( "job:assigned",
      of_attempt attempt
      @ [
          ("requester", str requester.did);
          ("askedOf", str worker.did);
          ("instrument", made_with "An application");
        ],
      [] )
  in
  let nothing = [ ("made", annotations 0) ] in
  let events =
    [
      taken 1;
      ( "job:failed",
        of_attempt 1
        @ [
            ("error", str "the model was unavailable");
            ("failureClass", str "transient");
            ("willRetry", `Bool true);
          ],
        nothing );
      taken 2;
      ("job:released", of_attempt 2, []);
      taken 3;
      ( "job:cancel-accepted",
        of_attempt 3
        @ [
            ("cancelRequestedBy", str canceller.did);
            ("instrument", made_with "Another application");
          ],
        [] );
      ( "job:completed",
        of_attempt 3 @ [ ("result", `Assoc [ ("found", `Int 2) ]) ],
        nothing );
    ]
  in
  List.iter
    (fun (type_, members, _) ->
      ignore (J.appended job type_ members : Yojson.Safe.t))
    events;
  let recorded = List.tl (A.stored w (Resource id)) in
  Check.equal "the events"
    (numbered_as (List.mapi (fun i (type_, _, _) -> (type_, i + 2)) events))
    (numbered_events recorded);
  List.iter2
    (fun (type_, members, filled_in) event ->
      Check.equal ("who recorded " ^ type_) (str job.dispatcher.did)
        (Check.at event [ "userId" ]);
      Check.equal type_
        (`Assoc (J.described job @ members @ filled_in))
        (Check.at event [ "payload" ]))
    events recorded;
  (* Each is published to the resource's scope. *)
  let completed, frame =
    scoped_fact follower "the scoped completion" "job:completed" id
  in
  Check.equal "the scoped completion's sequence number" (`Int 8)
    (Check.at frame.payload [ "metadata"; "sequenceNumber" ]);
  Check.equal "the scoped completion's id"
    (str (persisted_id frame))
    (match completed.id with Some i -> str i | None -> `Null);
  List.iter
    (fun channel ->
      ignore
        (scoped_fact follower ("the scoped " ^ channel) channel id
          : Bus_stream.message * Bus_stream.frame))
    [ "job:assigned"; "job:failed"; "job:released"; "job:cancel-accepted" ];
  (* The view counts them and is otherwise unchanged. *)
  Check.like "the view"
    (`Assoc
       [
         ("lastSequence", `Int 8);
         ( "annotations",
           `Assoc [ ("version", `Int 8); ("annotations", `List []) ] );
         ("resource", `Assoc [ ("archived", `Bool false) ]);
       ])
    (view w id)

(* A job that nobody held when it was cancelled: its end names no attempt. *)
let cancelled_unheld w =
  let requester = A.person w "requester" in
  let source = to_work_on w requester in
  let annotation_id = marked requester source (highlight source "worker" 2) in
  let does = J.yields "resource" @ [ ("annotationId", str annotation_id) ] in
  let job = J.asked ~does (dispatcher w) ~requester:requester.did source in
  let members =
    [
      ("requester", str requester.did); ("cancelRequestedBy", str requester.did);
    ]
  in
  let answer = J.appended job "job:cancelled" members in
  let event = last "the job's events" (events_of w job) in
  Check.equal "the event"
    (`Assoc (J.described job @ members))
    (Check.at event [ "payload" ]);
  Check.equal "the event, as the answer has it"
    (`List [ Check.at event [ "id" ] ])
    (`List
       (List.map
          (fun e -> Check.at e [ "id" ])
          (Check.list answer [ "events" ])))

(* That a rule asked for a job, and not whoever it is for (JOBS.md § job:ask),
   as the dispatcher says it of the taking and of the cancelling. *)
let by_a_rule w =
  let worker = A.worker w "ruled" in
  let requester = A.person w "requester" in
  let job = a_job ~does:(J.yields "anchored-text") w requester in
  let for_whom =
    [ ("requester", str requester.did); ("rule", str (Rule_jobs.name ())) ]
  in
  let events =
    [
      ("job:assigned", J.of_attempt worker 1 @ for_whom);
      ( "job:cancelled",
        J.of_attempt worker 1 @ for_whom
        @ [ ("cancelRequestedBy", str requester.did) ] );
    ]
  in
  List.iter
    (fun (type_, members) ->
      ignore (J.appended job type_ members : Yojson.Safe.t))
    events;
  Check.equal "what is recorded of the job"
    (`List
       (List.map
          (fun (_, members) -> `Assoc (J.described job @ members))
          events))
    (`List
       (List.map (fun event -> Check.at event [ "payload" ]) (events_of w job)))

(* Appended only where the log has as many of the job's events as the command
   says, whichever way it is wrong; and the answer tells what it did not know. *)
let only_as_known w =
  let worker = A.worker w "known" and other = A.worker w "unknown" in
  let requester = A.person w "requester" in
  let job = a_job w requester in
  let taken_by (holder : A.client) attempt =
    ( "job:assigned",
      J.of_attempt holder attempt @ [ ("requester", str requester.did) ] )
  in
  let holds what n (holder : A.client option) answer =
    Check.equal (what ^ ": how many events") (`Int n) (`Int (J.count answer));
    Check.equal (what ^ ": who holds it")
      (`List
         (match holder with Some holder -> [ str holder.did ] | None -> []))
      (`List
         (List.map
            (fun e -> Check.at e [ "payload"; "holder" ])
            (Check.list answer [ "events" ])));
    Check.equal
      (what ^ ": the log's events of it")
      (`Int n)
      (`Int (List.length (events_of w job)))
  in
  holds "one more known than there are" 0 None
    (J.append ~event:(taken_by worker 1) ~after:1 job);
  holds "as many" 1 (Some worker)
    (J.append ~event:(taken_by worker 1) ~after:0 job);
  holds "one fewer" 1 (Some worker)
    (J.append ~event:(taken_by other 1) ~after:0 job);
  holds "asked, with nothing to append" 1 (Some worker) (J.stands job)

let tells_the_last_attempt w =
  let worker = A.worker w "told-of" in
  let requester = A.person w "requester" in
  let job = a_job w requester in
  (* Another job on the same resource has events of its own. *)
  let beside = { job with id = Fresh.job_id () } in
  ignore (J.taken beside worker : int);
  let tells what expected =
    Check.equal what
      (`List (List.map (fun (type_, n) -> `List [ str type_; `Int n ]) expected))
      (`List
         (List.map
            (fun e ->
              `List
                [ Check.at e [ "type" ]; Check.at e [ "payload"; "attempt" ] ])
            (Check.list (J.stands job) [ "events" ])))
  in
  tells "before anybody takes it" [];
  let first = J.taken job worker in
  J.over job worker first "job:failed";
  tells "once it failed" [ ("job:assigned", 1); ("job:failed", 1) ];
  let second = J.taken job worker in
  tells "once it is taken again" [ ("job:assigned", 2) ];
  ignore
    (J.appended job "job:cancel-accepted"
       (J.of_attempt worker second
       @ [ ("cancelRequestedBy", str requester.did) ])
      : Yojson.Safe.t);
  J.over job worker second "job:cancelled";
  tells "once it is cancelled"
    [ ("job:assigned", 2); ("job:cancel-accepted", 2); ("job:cancelled", 2) ]

let of_no_resource w =
  let requester = A.person w "requester" in
  let dispatcher = dispatcher w in
  let worker = A.worker w "nowhere" in
  List.iter
    (fun id ->
      let job = J.asked dispatcher ~requester:requester.did id in
      List.iter
        (fun (what, event) ->
          let answer =
            A.request dispatcher "job:append" (J.command ?event ~after:0 job)
          in
          Check.that (what ^ " is refused") (not answer.ok);
          Check.equal what
            (refusal_body ~channel:"job:append" "resource-not-found" [])
            answer.payload)
        [
          ("asking alone", None);
          ( "an event",
            Some
              ( "job:assigned",
                J.of_attempt worker 1 @ [ ("requester", str requester.did) ] )
          );
        ];
      Check.that (id ^ " has no log")
        (not (List.mem id (A.recorded_resources w))))
    unused_ids

(* ── What was made for a job ─────────────────────────────────────────── *)

(* A write by [c] of [batch] on [id], [cited]; and its answer, as a whole. *)
let commits (c : A.client) ?cited id batch =
  Check.equal "the commit"
    (`Assoc
       [ ("persisted", `Int (List.length batch)); ("annotationIds", ids batch) ])
    (A.ask c "mark:commit" (commit ?cited id batch))

let delete (c : A.client) id annotation_id =
  ignore
    (A.ask c "mark:delete"
       (`Assoc [ ("resourceId", str id); ("annotationId", str annotation_id) ])
      : Yojson.Safe.t)

(* An upload of [content] for [job] by [worker], [cited], of the resource the
   job is made from. *)
let upload w (worker : A.client) ?key (job : J.t) ~cited fields content =
  A.upload w ?key worker.did
    (J.in_a_form cited @ (("sourceResourceId", job.resource_id) :: fields))
    content

(* What [worker] makes for [job], called [name]: the new resource. *)
let makes w worker job attempt name =
  A.recorded_id
    (upload w worker job ~cited:(J.cited job attempt)
       (fields name (a_place "md"))
       text)

(* What [worker] sends of the text of [id], read from [content]. *)
let gives w (worker : A.client) ?(cited = []) ?replaces id content bytes =
  A.add w worker.did id
    (J.in_a_form cited @ Page_anchored_text.stated ?replaces (A.sha256 content))
    bytes

let given what (reply : Call.reply) =
  Check.equal (what ^ ": " ^ reply.text) (`Int 200) (`Int reply.status)

(* Added for the job and still there: not one that somebody had recorded, not
   one deleted since, and none of anybody else's. One that an earlier attempt
   added counts, once. *)
let made_annotations w =
  let worker = A.worker w "counted" in
  let requester = A.person w "requester" in
  let job = a_job w requester in
  let id = job.resource_id in
  let there = whole id "worker" and deleted = whole id "reads" in
  let kept = whole id "marks" and later = whole id "this" in
  commits requester id [ there ];
  let first = J.taken job worker in
  stands "once it is taken" job 1 (annotations 0);
  commits worker ~cited:(J.cited job first) id [ there; deleted; kept ];
  delete requester id (id_of deleted);
  commits requester id [ whole id "up" ];
  stands "while it runs" job 1 (annotations 1);
  J.over job worker first "job:failed";
  let second = J.taken job worker in
  commits worker ~cited:(J.cited job second) id [ kept; later ];
  (* By the record, whatever the command says. *)
  let answer =
    J.appended job "job:completed"
      (("made", annotations 99) :: J.of_attempt worker second)
  in
  made_is "the answer" (annotations 2) answer;
  Check.equal "what each end says"
    (`List [ annotations 1; annotations 2 ])
    (`List
       (List.filter_map
          (fun e -> Protocol.at e [ "payload"; "made" ])
          (events_of w job)))

(* The id is the job's alone, so whoever looks for what it made knows where. *)
let id_of_what_it_makes (job : J.t) =
  String.sub (A.sha256 (Yojson.Safe.to_string (`List [ str job.id ]))) 0 32

let made_resource w =
  let worker = A.worker w "maker" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  stands "before it makes one" job 1 `Null;
  let id = makes w worker job attempt "Made" in
  Check.equal "its id" (str (id_of_what_it_makes job)) (str id);
  let made = resource id "Made" in
  (* The making is one of the job's events, though another log has it: who does
     not know of it has nothing appended. *)
  stands "once it made one" job 2 made;
  let unknown =
    J.append ~event:("job:released", J.of_attempt worker attempt) ~after:1 job
  in
  Check.equal "how many events, to one that did not know" (`Int 2)
    (`Int (J.count unknown));
  Check.equal "the job's events" (strs [ "job:assigned" ])
    (types_of (events_of w job));
  made_is "the end" made
    (Check.at
       (last "the answer's events"
          (Check.list
             (J.appended job "job:completed" (J.of_attempt worker attempt))
             [ "events" ]))
       [ "payload" ])

let made_text w =
  let worker = A.worker w "reader" in
  let requester = A.person w "requester" in
  let made what bytes =
    let content = "%PDF-1.7 to be read, for " ^ what in
    let job =
      J.asked ~does:(J.yields "anchored-text") (dispatcher w)
        ~requester:requester.did
        (a_pdf w requester content)
    in
    let attempt = J.taken job worker in
    stands (what ^ ", before it is added") job 1 `Null;
    given what
      (gives w worker ~cited:(J.cited job attempt) job.resource_id content bytes);
    Check.like
      (what ^ ": the event that adds it")
      (`Assoc
         [
           ("type", str "yield:representation-added");
           ("userId", str worker.did);
           ("payload", `Assoc [ ("jobId", str job.id) ]);
         ])
      (last "the stream" (A.stored w (Resource job.resource_id)));
    stands (what ^ ", once it is added") job 1 (anchored_text bytes);
    (* Whatever became of it since. *)
    given "one in its place"
      (gives w requester ~replaces:(A.sha256 bytes) job.resource_id content
         (Page_anchored_text.saying ("Typed out, in place of " ^ what)));
    stands (what ^ ", once another took its place") job 1 (anchored_text bytes)
  in
  made "a text" (Page_anchored_text.saying "What it says");
  made "a decline" (Page_anchored_text.declining "encrypted")

(* ── What a holder writes for a job ─────────────────────────────────── *)

(* Who a write by [worker] for a job of [requester]'s is attributed to. *)
let attributed (requester : A.client) (worker : A.client) =
  attributed (person requester.did) (software worker.did)

let marks_added w id =
  List.filter (of_type "mark:added") (A.stored w (Resource id))

let added_for (job : J.t) requester (worker : A.client) event =
  Check.equal "the event's userId" (str worker.did)
    (Check.at event [ "userId" ]);
  Check.equal "the event's job" (str job.id)
    (Check.at event [ "payload"; "jobId" ]);
  Check.matching "the annotation"
    (attributed requester worker)
    (Check.at event [ "payload"; "annotation" ])

let highlights_worker id = highlight id "worker" (offset_in text "worker")

let requested ?(cited = []) id request : Yojson.Safe.t =
  `Assoc ([ ("resourceId", str id); ("request", request) ] @ cited)

let annotations_attributed w =
  let worker = A.worker w "annotator" in
  let requester = A.person w "requester" in
  let job, attempt = held w worker requester in
  let id = job.resource_id and cited = J.cited job attempt in
  let batch = [ whole id "worker"; whole id "marks" ] in
  (* Who the worker is, the record says of its DID; which model it asked, the
     worker says, and the record keeps the two apart. *)
  let instrument =
    made_with "gemma2:27b" ~settings:[ ("temperature", `Int 0) ]
  in
  ignore
    (A.ask worker "mark:commit" (said_with instrument (commit ~cited id batch))
      : Yojson.Safe.t);
  ignore
    (A.ask worker "mark:create-request"
       (said_with instrument (requested ~cited id (highlights_worker id)))
      : Yojson.Safe.t);
  let recorded = marks_added w id in
  Check.equal "the annotations recorded" (`Int 3) (`Int (List.length recorded));
  List.iter
    (fun event ->
      added_for job requester worker event;
      says "the event" (Some instrument) event)
    recorded;
  stands "the job" job 1 (annotations 3)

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

let generated_attributed w =
  let worker = A.worker w "writer" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  let generated =
    A.recorded_id
      (upload w worker job ~cited:(J.cited job attempt)
         (fields "Generated" (a_place "md")
         @ [
             ("generationPrompt", "Write about it");
             (* Read past, as any field its schema does not name is. *)
             ("generator", Yojson.Safe.to_string (described worker.did));
           ])
         text)
  in
  let created = List.hd (A.stored w (Resource generated)) in
  Check.matching "the generated resource's record"
    [ ("type", str "yield:created"); ("userId", str worker.did) ]
    created;
  Check.matching "the record's payload"
    ([
       ("jobId", str job.id);
       ("generatedFrom", `Assoc [ ("resourceId", str job.resource_id) ]);
     ]
    @ attributed requester worker)
    (Check.at created [ "payload" ]);
  Check.matching "the generated resource"
    (("wasDerivedFrom", str job.resource_id)
    :: List.remove_assoc "creator" (attributed requester worker))
    (Check.at (view w generated) [ "resource" ])

let written_on_what_it_made w =
  let worker = A.worker w "citer" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  let cited = J.cited job attempt in
  let content = "%PDF-1.7 made for the job" in
  let id =
    A.recorded_id
      (upload w worker job ~cited
         (("format", pdf) :: fields "Made" (a_place "pdf"))
         content)
  in
  let batch = [ whole id "worker"; whole id "marks" ] in
  commits worker ~cited id batch;
  let recorded = marks_added w id in
  Check.equal "the annotations recorded" (`Int 2) (`Int (List.length recorded));
  List.iter (added_for job requester worker) recorded;
  given "its text"
    (gives w worker ~cited id content
       (Page_anchored_text.saying "What it says"));
  Check.equal "the job the text was added for" (str job.id)
    (Check.at
       (last "the stream" (A.stored w (Resource id)))
       [ "payload"; "jobId" ]);
  (* The job made a resource, whatever it wrote on it. *)
  stands "the job" job 2 (resource id "Made")

(* A stop that was asked for takes nothing from who holds the job. *)
let stop_requested w =
  let worker = A.worker w "asked-to-stop" in
  let requester = A.person w "requester" in
  let job, attempt = held w worker requester in
  ignore
    (J.appended job "job:cancel-accepted"
       (J.of_attempt worker attempt
       @ [ ("cancelRequestedBy", str requester.did) ])
      : Yojson.Safe.t);
  commits worker ~cited:(J.cited job attempt) job.resource_id
    [ whole job.resource_id "worker" ]

(* ── The link to what a job made ────────────────────────────────────── *)

let link_to target =
  `Assoc
    [
      ("type", str "SpecificResource");
      ("source", str target);
      ("purpose", str "linking");
    ]

(* The annotation that links [source], as a whole, to [made]: as an SDK's
   [annotationOfResource] builds one (definitions/tables/annotations/
   builder_cases.ml), attributed as the job's. *)
let linking_annotation source made requester worker =
  let body = link_to made in
  [
    ("@context", annotation_constant "@context");
    ("type", annotation_constant "type");
    ("id", str (Annotation_id.derived ~body source "linking" (str "")));
    ("motivation", str "linking");
    ("target", `Assoc [ ("source", str source) ]);
    ("body", body);
  ]
  @ attributed requester worker

(* [event] is the link that the making of [made] for [job] recorded. *)
let links (job : J.t) requester (worker : A.client) made event =
  added_for job requester worker event;
  match Check.at event [ "payload"; "annotation" ] with
  | `Assoc members ->
      Check.equal "the link"
        (`Assoc (linking_annotation job.resource_id made requester worker))
        (`Assoc (List.remove_assoc "created" members))
  | other -> failwith (Check.shown other ^ " is no annotation")

let linked_from_its_resource w =
  let worker = A.worker w "linker" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  let place = a_place "md" and instrument = made_with "gemma2:27b" in
  let send () =
    A.recorded_id
      (upload w worker job ~cited:(J.cited job attempt)
         (form_with instrument :: fields "Linked" place)
         text)
  in
  let id = send () in
  (* Read as the answer arrives, with nothing waited for: the link is recorded
     before it is sent. *)
  let source = A.Resource job.resource_id in
  let recorded = A.stored w source in
  let link = last "the stream" recorded in
  links job requester worker id link;
  says "the link" (Some instrument) link;
  (* Sent again, it makes no second link; and none in place of one that somebody
     has deleted since. *)
  Check.equal "the resource, sent again" (str id) (str (send ()));
  delete requester job.resource_id
    (A.string_member "id" (Check.at link [ "payload"; "annotation" ]));
  Check.equal "the resource, sent once more" (str id) (str (send ()));
  Check.equal "the source's events"
    (`Int (List.length recorded + 1))
    (`Int (List.length (A.stored w source)))

(* The Archivist ends between a resource's record and its link's, played out:
   the source's log loses the link, and the very upload is sent again. *)
let link_made_up_for w =
  let worker = A.worker w "cut-short" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  let place = a_place "md" in
  let send () =
    A.recorded_id
      (upload w worker job ~cited:(J.cited job attempt)
         (fields "Cut short" place) text)
  in
  let id = send () in
  let source = A.Resource job.resource_id in
  let file = A.stream_dir w source // A.first_event_file () in
  let kept =
    match List.rev (String.split_on_char '\n' (A.read_file file)) with
    | "" :: _ :: before -> String.concat "\n" (List.rev ("" :: before))
    | _ -> failwith "the source's log ends in no line"
  in
  ignore (Archivist.stop w.archivist : int option);
  A.write_file file kept;
  A.restart w;
  Check.equal "the source's links, one's line lost" (`List [])
    (`List (marks_added w job.resource_id));
  Check.equal "the resource, sent again" (str id) (str (send ()));
  match marks_added w job.resource_id with
  | [ link ] -> links job requester worker id link
  | links ->
      failwith (Printf.sprintf "the source has %d links" (List.length links))

(* The job's annotation is the one the link is added to, so an upload names
   it, and names none where the job is about none. *)
let linked_from_its_annotation w =
  let worker = A.worker w "binder" in
  let requester = A.person w "requester" in
  let source = to_work_on w requester in
  let annotated = marked requester source (highlights_worker source) in
  let another = marked requester source (highlights_worker source) in
  let about annotation =
    J.asked (dispatcher w) ~requester:requester.did source
      ~does:
        (J.yields "resource"
        @
        match annotation with
        | Some id -> [ ("annotationId", str id) ]
        | None -> [])
  in
  let send job attempt annotation =
    upload w worker job ~cited:(J.cited job attempt)
      ((match annotation with
         | Some id -> [ ("sourceAnnotationId", id) ]
         | None -> [])
      @ fields "Bound" (a_place "md"))
      text
  in
  let refused what job annotation =
    let attempt = J.taken job worker in
    holds_http_error what "upload-job-not-for-this"
      [
        ( "refusal",
          refusal ~channel:"yield:create" "job-not-for-this"
            [ ("jobId", job.J.id); ("resourceId", source) ] );
      ]
      (send job attempt annotation)
  in
  refused "an upload that names another annotation" (about (Some annotated))
    (Some another);
  refused "one that names none" (about (Some annotated)) None;
  refused "one that names one, for a job about none" (about None)
    (Some annotated);
  let job = about (Some annotated) in
  let attempt = J.taken job worker in
  let id = A.recorded_id (send job attempt (Some annotated)) in
  Check.like "the link"
    (`Assoc
       [
         ("type", str "mark:body-updated");
         ("userId", str worker.did);
         ( "payload",
           `Assoc
             [
               ("annotationId", str annotated);
               ( "operations",
                 `List [ `Assoc [ ("op", str "add"); ("item", link_to id) ] ] );
             ] );
       ])
    (last "the stream" (A.stored w (Resource source)))

(* ── One resource for a job ─────────────────────────────────────────── *)

let made_once w =
  let worker = A.worker w "once" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  let cited = J.cited job attempt in
  let place = a_place "md" and elsewhere = a_place "md" in
  let sent = fields "Made once" place in
  let send ?key fields content =
    upload w worker ?key job ~cited fields content
  in
  let id = A.recorded_id (send sent text) in
  let before = A.recorded_resources w in
  let source = List.length (A.stored w (Resource job.resource_id)) in
  (* Another key names no other resource: the job's id does. *)
  Check.equal "the same, under another key" (str id)
    (str (A.recorded_id (send sent text)));
  let refused = refusal ~channel:"yield:create" "job-made-another" in
  let fill = [ ("jobId", job.id); ("resourceId", id) ] in
  List.iter
    (fun (what, fields, content) ->
      holds_http_error what "upload-job-made-another"
        [ ("refusal", refused fill) ]
        (send fields content))
    [
      ("one of another name", fields "Made twice" place, text);
      ("one at another place", fields "Made once" elsewhere, text);
      ("one of other bytes", sent, "Other prose.\n");
    ];
  (* The bus is held to the same. *)
  let create name uri content =
    `Assoc
      ([
         ("name", str name);
         ("storageUri", str uri);
         ("contentChecksum", str (A.sha256 content));
         ("byteSize", `Int (String.length content));
         ("format", str "text/markdown");
         ("generatedFrom", `Assoc [ ("resourceId", str job.resource_id) ]);
       ]
      @ cited)
  in
  Check.equal "the same, by yield:create" (str id)
    (Check.at
       (A.ask worker "yield:create" (create "Made once" place text))
       [ "resourceId" ]);
  Check.equal "another, by yield:create"
    (str (refused fill))
    (str (A.refused worker "yield:create" (create "Made twice" place text)));
  Check.equal "the resources recorded" (strs before)
    (strs (A.recorded_resources w));
  Check.equal "the source's events" (`Int source)
    (`Int (List.length (A.stored w (Resource job.resource_id))));
  Check.that "nothing is stored elsewhere"
    (not (Sys.file_exists (A.content_path w elsewhere)));
  Check.equal "the bytes at its place" (str text)
    (str (A.read_file (A.content_path w place)))

(* [yield:create] for a job makes the resource an upload for it would. *)
let made_on_the_bus w =
  let worker = A.worker w "on-the-bus" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  let place = a_place "md" in
  A.write w place text;
  let id =
    A.string_member "resourceId"
      (A.ask worker "yield:create"
         (`Assoc
            ([
               ("name", str "On the bus");
               ("storageUri", str place);
               ("contentChecksum", str (A.sha256 text));
               ("byteSize", `Int (String.length text));
               ("format", str "text/markdown");
               ("generatedFrom", `Assoc [ ("resourceId", str job.resource_id) ]);
             ]
            @ J.cited job attempt)))
  in
  Check.equal "its id" (str (id_of_what_it_makes job)) (str id);
  links job requester worker id
    (last "the stream" (A.stored w (Resource job.resource_id)))

(* ── The writes for a job that are refused ──────────────────────────── *)

(* One way to write for a job: send [who]'s write that says [cited], and hold
   its answer to the refusal [name], filled. *)
type way = {
  called : string;
  refused :
    string ->
    A.client ->
    (string * Yojson.Safe.t) list ->
    string ->
    (string * string) list ->
    unit;
}

let by_command channel payload =
  {
    called = channel;
    refused =
      (fun what who cited name fill ->
        Check.equal what
          (str (refusal ~channel name fill))
          (str (A.refused who channel (payload cited))));
  }

(* How [POST /resources] answers a refusal of [yield:create]'s. *)
let upload_error = function
  | "unassigned-job" | "not-the-holder" | "attempt-not-open" ->
      "upload-job-not-held"
  | "job-half-cited" | "sourceless-create" | "job-not-for-this" ->
      "upload-job-not-for-this"
  | name -> failwith (name ^ " is no refusal of an upload for a job")

(* How [POST /resources/{id}/representations] answers the like of a text. *)
let text_error = function
  | "unassigned-job" -> "representation-text-unassigned"
  | "not-the-holder" -> "representation-text-not-the-holder"
  | "attempt-not-open" -> "representation-text-attempt-not-open"
  | "job-half-cited" -> "representation-text-half-cited"
  | "job-not-for-this" -> "representation-text-of-another-job"
  | name -> failwith (name ^ " is no refusal of a text for a job")

let annotating id =
  [
    by_command "mark:commit" (fun cited ->
        commit ~cited id [ whole id "worker" ]);
    by_command "mark:create-request" (fun cited ->
        requested ~cited id (highlights_worker id));
  ]

(* The place is the one every case names, so that what is stored for a write that
   is refused is found there. *)
let making w ~place id =
  [
    by_command "yield:create" (fun cited ->
        `Assoc
          ([
             ("name", str "Refused");
             ("storageUri", str place);
             ("contentChecksum", str (A.sha256 text));
             ("byteSize", `Int (String.length text));
             ("format", str "text/markdown");
             ("generatedFrom", `Assoc [ ("resourceId", str id) ]);
           ]
          @ cited));
    {
      called = "an upload of a resource";
      refused =
        (fun what who cited name fill ->
          holds_http_error what (upload_error name)
            [ ("refusal", refusal ~channel:"yield:create" name fill) ]
            (A.upload w who.did
               (J.in_a_form cited
               @ (("sourceResourceId", id) :: fields "Refused" place))
               text));
    };
  ]

let telling w id content =
  [
    {
      called = "an upload of a text";
      refused =
        (fun what who cited name fill ->
          holds_http_error what (text_error name) fill
            (gives w who ~cited id content
               (Page_anchored_text.saying "What it says")));
    };
  ]

let to_be_read = "%PDF-1.7 to be read"

(* What each kind of job does; how a resource for one is made; and the ways
   there are to write what it is for on that resource, or from it. *)
let kinds w ~place =
  [
    ("a job that annotates", J.marks, to_work_on w, annotating);
    ( "a job that makes a resource",
      J.yields "resource",
      to_work_on w,
      making w ~place );
    ( "a job that makes a text",
      J.yields "anchored-text",
      (fun requester -> a_pdf w requester to_be_read),
      fun id -> telling w id to_be_read );
  ]

(* [run] refuses writes: afterwards nothing is recorded but what the
   dispatcher had appended, no resource is made, and nothing is at [place]. *)
let nothing_written w ~place (run : (J.t -> unit) -> unit) =
  let jobs = ref [] in
  let before = ref [] in
  let made (job : J.t) =
    jobs := job :: !jobs;
    before := A.recorded_resources w
  in
  run made;
  List.iter
    (fun (job : J.t) ->
      List.iter
        (fun event ->
          Check.that
            (Check.shown event ^ " is recorded of " ^ job.resource_id)
            (List.mem
               (Check.at event [ "userId" ])
               [ str job.requester; str job.dispatcher.did ]))
        (A.stored w (Resource job.resource_id)))
    !jobs;
  Check.equal "the resources recorded" (strs !before)
    (strs (A.recorded_resources w));
  Check.that "nothing is stored"
    (not (Sys.file_exists (A.content_path w place)))

(* A write for a job is taken from who holds it, in the attempt they hold it in,
   and only while that is open. *)
let from_its_holder_alone w =
  let holder = A.worker w "holder" and other = A.worker w "another" in
  let requester = A.person w "requester" in
  let place = a_place "md" in
  nothing_written w ~place @@ fun made ->
  List.iter
    (fun (kind, does, a_resource, ways) ->
      let fresh () =
        let job =
          J.asked ~does (dispatcher w) ~requester:requester.did
            (a_resource requester)
        in
        made job;
        job
      in
      let refused what (job : J.t) who cited name fill =
        List.iter
          (fun way ->
            way.refused
              (Printf.sprintf "%s, by %s: %s" kind way.called what)
              who cited name fill)
          (ways job.resource_id)
      in
      let not_open what (job : J.t) attempt =
        refused what job holder (J.cited job attempt) "attempt-not-open"
          [ ("jobId", job.id); ("attempt", string_of_int attempt) ]
      in
      let not_theirs what (job : J.t) (now : A.client) (who : A.client) attempt
          =
        refused what job who (J.cited job attempt) "not-the-holder"
          [ ("jobId", job.id); ("holder", now.did); ("writer", who.did) ]
      in
      let job = fresh () in
      refused "nobody has taken it" job holder (J.cited job 1) "unassigned-job"
        [ ("jobId", job.id); ("resourceId", job.resource_id) ];
      let first = J.taken job holder in
      not_theirs "somebody else holds it" job holder other first;
      not_open "the attempt is none yet" job (first + 1);
      List.iter
        (fun half ->
          refused "half cited" job holder [ half ] "job-half-cited" [])
        (J.cited job first);
      J.over job holder first "job:released";
      let second = J.taken job holder in
      not_open "they hold it again, in another attempt" job first;
      J.over job holder second "job:failed";
      ignore (J.taken job other : int);
      not_theirs "somebody else took it since" job other holder second;
      List.iter
        (fun (type_, _) ->
          let job = fresh () in
          let attempt = J.taken job holder in
          J.over job holder attempt type_;
          not_open ("the attempt is over, by " ^ type_) job attempt)
        (J.ends job))
    (kinds w ~place)

(* What a job is for is all that is written for it: each kind of job, and every
   way to write what another kind is for. *)
let for_what_it_is w =
  let worker = A.worker w "beside-the-point" in
  let requester = A.person w "requester" in
  let place = a_place "md" in
  nothing_written w ~place @@ fun made ->
  let kinds = kinds w ~place in
  List.iter
    (fun (kind, does, a_resource, _) ->
      let job =
        J.asked ~does (dispatcher w) ~requester:requester.did
          (a_resource requester)
      in
      made job;
      let attempt = J.taken job worker in
      List.iter
        (fun (another, _, _, ways) ->
          if another <> kind then
            List.iter
              (fun way ->
                way.refused
                  (Printf.sprintf "%s, by %s" kind way.called)
                  worker (J.cited job attempt) "job-not-for-this"
                  [ ("jobId", job.id); ("resourceId", job.resource_id) ])
              (ways job.resource_id))
        kinds)
    kinds

let names_what_it_is_made_from w =
  let worker = A.worker w "sourceless" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  holds_http_error "an upload that names no resource it was made from"
    "upload-job-not-for-this"
    [ ("refusal", refusal ~channel:"yield:create" "sourceless-create" []) ]
    (A.upload w worker.did
       (J.in_a_form (J.cited job attempt) @ fields "Sourceless" (a_place "md"))
       text)

(* On a resource that is not the job's, nor made for it. *)
let elsewhere w =
  let worker = A.worker w "trespasser" and other = A.worker w "bystander" in
  let requester = A.person w "requester" in
  let making () = held ~does:(J.yields "resource") w worker requester in
  let job, attempt = making () in
  let generated = makes w worker job attempt "Made" in
  let another, its_attempt = making () in
  let by_another = makes w worker another its_attempt "Made for another job" in
  let marking, marking_attempt = held w worker requester in
  let untouched = to_work_on w requester in
  let refused what (who : A.client) (job : J.t) attempt id name fill =
    List.iter
      (fun way ->
        way.refused
          (Printf.sprintf "%s, by %s" what way.called)
          who (J.cited job attempt) name
          (("jobId", job.id) :: fill))
      (annotating id)
  in
  let unassigned what job attempt id =
    refused what worker job attempt id "unassigned-job" [ ("resourceId", id) ]
  in
  unassigned "on a resource the job has nothing to do with" job attempt
    untouched;
  unassigned "on what was made for another job" job attempt by_another;
  unassigned "on another resource than the job annotates" marking
    marking_attempt untouched;
  refused "by another, on what was made for the job" other job attempt generated
    "not-the-holder"
    [ ("holder", worker.did); ("writer", other.did) ];
  J.over job worker attempt "job:completed";
  refused "on what was made for the job, once it is over" worker job attempt
    generated "attempt-not-open"
    [ ("attempt", string_of_int attempt) ];
  List.iter
    (fun id ->
      Check.equal
        ("the annotations recorded on " ^ id)
        (`List [])
        (`List (marks_added w id)))
    [ untouched; by_another; generated ]

let says_no_maker w =
  let worker = A.worker w "naming" in
  let requester = A.person w "requester" in
  let job, attempt = held w worker requester in
  let id = job.resource_id in
  let named = whole id "worker" ~extra:[ ("generator", software worker.did) ] in
  Check.equal "the refusal of an annotation that names its maker"
    (str
       (refusal ~channel:"mark:commit" "annotation-with-provenance"
          [ ("member", "generator"); ("annotationId", id_of named) ]))
    (str
       (A.refused worker "mark:commit"
          (commit ~cited:(J.cited job attempt) id [ named ])));
  Check.equal "the annotations recorded" (`List []) (`List (marks_added w id))

(* ── What is deleted while a job runs ────────────────────────────────── *)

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

(* A batch sent again, and one that a later attempt makes. *)
let deleted_since w =
  let worker = A.worker w "again" in
  let requester = A.person w "requester" in
  let job, first = held w worker requester in
  let id = job.resource_id in
  let deleted = whole id "worker" and kept = whole id "marks" in
  let commits attempt batch =
    commits worker ~cited:(J.cited job attempt) id batch
  in
  commits first [ deleted; kept ];
  delete requester id (id_of deleted);
  commits first [ deleted; kept ];
  J.over job worker first "job:failed";
  let second = J.taken job worker in
  (* A removal of what was never there is no deletion of it. *)
  let late = whole id "reads" in
  delete requester id (id_of late);
  commits second [ deleted; kept; late ];
  Check.equal "what its stream says"
    (`List
       [ added deleted; added kept; removed deleted; removed late; added late ])
    (added_and_removed w id);
  holds w id [ kept; late ]

let deleted_from_made w =
  let worker = A.worker w "again-on-made" in
  let requester = A.person w "requester" in
  let job, attempt = held ~does:(J.yields "resource") w worker requester in
  let generated = makes w worker job attempt "Made" in
  let deleted = whole generated "worker" and kept = whole generated "marks" in
  let commits = commits worker ~cited:(J.cited job attempt) generated in
  commits [ deleted; kept ];
  delete requester generated (id_of deleted);
  commits [ deleted; kept ];
  Check.equal "what its stream says"
    (`List [ added deleted; added kept; removed deleted ])
    (added_and_removed w generated);
  holds w generated [ kept ]

(* Neither annotation is the job's own: somebody recorded both before it. *)
let deleted_before w =
  let worker = A.worker w "afresh" in
  let requester = A.person w "requester" in
  (* Another job was taken on it first: only this job's own first attempt
     counts. *)
  let earlier, _ = held w worker requester in
  let id = earlier.resource_id in
  let before = whole id "worker" and since = whole id "marks" in
  let sent = [ before; since ] in
  commits requester id sent;
  delete requester id (id_of before);
  let job = { earlier with id = Fresh.job_id () } in
  let attempt = J.taken job worker in
  (* Removed again, it was not there to be removed. *)
  delete requester id (id_of before);
  delete requester id (id_of since);
  commits worker ~cited:(J.cited job attempt) id sent;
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
  commits requester id sent;
  holds w id [ before; since ]

let tests implementations =
  with_archivist implementations "a job, in the record"
    [
      case
        "has its events appended to its resource's log, as the dispatcher's, \
         and each end says what was made"
        lifecycle;
      case "that nobody held is cancelled in no attempt" cancelled_unheld;
      case
        "has it recorded that a rule asked for it, where it is taken and where \
         it is cancelled"
        by_a_rule;
      case
        "has an event appended only by who knows how many it has, and tells \
         the others"
        only_as_known;
      case "is told of by its last attempt" tells_the_last_attempt;
      case "on a resource the knowledge base does not hold has no log"
        of_no_resource;
      case
        "made the annotations that were added for it and are still there, \
         whatever its end is sent with"
        made_annotations;
      case
        "made the one resource whose id is the job's, and the making counts \
         among its events"
        made_resource;
      case "made the text, or the decline, that was added for it" made_text;
      case
        "has its holder's annotations recorded as asked for by whoever it is \
         for, each with the job"
        annotations_attributed;
      case
        "has the resource made for it recorded as asked for by whoever it is \
         for"
        generated_attributed;
      case
        "has the annotations and the text of what was made for it recorded as \
         its own"
        written_on_what_it_made;
      case
        "is its holder's until they say how it ended, a stop asked for or not"
        stop_requested;
      case
        "that makes a resource has it linked from the resource it is about, \
         before the upload is answered, once"
        linked_from_its_resource;
      case "has a link that was not recorded made when its upload is sent again"
        link_made_up_for;
      case
        "about an annotation has what it made linked from that one, which its \
         upload names"
        linked_from_its_annotation;
      case
        "makes one resource: the same again is that one, and another is \
         refused, by upload and on the bus"
        made_once;
      case "makes the same resource by yield:create" made_on_the_bus;
      case
        "is written for by its holder alone, in the attempt they hold and \
         while it is open"
        from_its_holder_alone;
      case "is written for with nothing but what it is for" for_what_it_is;
      case "has what is made for it say what it was made from"
        names_what_it_is_made_from;
      case
        "is written for on its own resource and on the one made for it, and on \
         no other"
        elsewhere;
      case "refuses its holder an annotation that says who made it"
        says_no_maker;
      case
        "does not bring back what somebody deleted while it ran, when a batch \
         is sent again or a later attempt makes it"
        deleted_since;
      case "does not bring back what somebody deleted from the resource it made"
        deleted_from_made;
      case
        "records an annotation somebody deleted before it was first taken, and \
         none deleted since, whoever had made it"
        deleted_before;
    ]
