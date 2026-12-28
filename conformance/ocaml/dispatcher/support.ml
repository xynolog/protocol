(* What the dispatcher files share: a file's cases run against a dispatcher
   world of their own, and what a case reads of a job. *)

open Xynolog_conformance
include Dispatcher_case

let with_dispatcher = with_dispatcher ~suite:"dispatcher"

let is_time what json path =
  match Protocol.at json path with
  | Some (`String moment) ->
      Check.that
        (Printf.sprintf "%s, %s, is a time" what moment)
        (Result.is_ok (Ptime.of_rfc3339 moment))
  | _ ->
      failwith (Printf.sprintf "%s: %s holds no time" what (Check.shown json))

(* The moment at [path] of [json], which must be a time. *)
let moment json path =
  match Ptime.of_rfc3339 (D.text json path) with
  | Ok (t, _, _) -> t
  | Error _ ->
      failwith
        (Printf.sprintf "%s at %s is not a time" (Check.shown json)
           (String.concat "." path))

let has what json path =
  Check.that
    (Printf.sprintf "%s: %s holds %s" what (Check.shown json)
       (String.concat "." path))
    (Protocol.at json path <> None)

(* How many times [job] has been written. *)
let revision_of job =
  match Check.at job [ "metadata"; "revision" ] with
  | `Int n -> n
  | other -> failwith (Check.shown other ^ " is no revision")

let revision_is n job = revision_of job = n

(* Whether [announced], a job:announce, says that its job stands as [holds]
   accepts it. *)
let says holds announced =
  match Protocol.at announced [ "job" ] with
  | Some job -> holds job
  | None -> false

(* Whether [announced] says that the queue has let go of its job. *)
let lets_go announced = Protocol.at announced [ "job" ] = None

(* A job of [resource_id] that [c] asked for and had stopped as it waited. *)
let cancelled_job ~resource_id c =
  D.stopped c (mark ~resource_id c [ motivation "commenting" ])

(* A job for the text of a PDF of the resource [resource_id], as a job:create
   says it. [extra] is over its params. *)
let for_a_text ?extra resource_id =
  D.description ~resource_id "yield" (D.text_of_a_pdf ?extra ())

(* A job:create of [job], under a key of its own. *)
let asking_for job = `Assoc [ ("key", str (Fresh.uuid ())); ("job", job) ]

(* What a rule says of the job it asks for, for the text of [resource_id], while
   its bytes are of one checksum: its id. *)
let rules_id resource_id =
  Rule_jobs.derived ~resource_id ~checksum:(String.make 64 'c') 1

(* That job, asked for as the Steward asks, for [requester], and the resource a
   new one unless it is named: its id. *)
let asked_by_a_rule ?extra ?(resource_id = D.resource_id ())
    ?(requester = "did:web:record.example:users:somebody") w =
  let job_id = rules_id resource_id in
  let answer =
    D.ask (D.sidecar w "asker") ~job_id ~requester ~rule:(Rule_jobs.name ())
      (for_a_text ?extra resource_id)
  in
  if not answer.ok then D.refused_with "job:ask" answer;
  Check.equal "the job the queue has" (str job_id)
    (str (D.id_of (D.response answer [])));
  job_id

(* Put [record] in the queue's bucket itself, under [key]: one that no frame
   leaves there. *)
let store (w : D.t) key record =
  let bucket = (Protocol.tables ()).jobs_storage.bucket.name in
  let broker = Nats.connect w.broker.port in
  Fun.protect ~finally:broker.close @@ fun () ->
  ignore
    (Nats.accepted broker (Printf.sprintf "$KV.%s.%s" bucket key) record
      : Yojson.Safe.t)

(* The place just after [job], in the order jobs are listed in. *)
let place_of job =
  let member name = (name, Check.at job [ "metadata"; name ]) in
  `Assoc [ member "created"; member "id" ]

(* A page of the queue's jobs, which begins the next at [next]. *)
let page ?next jobs ~total ~limit =
  `Assoc
    ([ ("jobs", `List jobs); ("total", `Int total); ("limit", `Int limit) ]
    @ match next with Some place -> [ ("next", place) ] | None -> [])

(* An annotation on [source_resource], as the focus of a gathered context:
   its id, and the focus. *)
let annotation_on source_resource =
  let id = "ann-" ^ Fresh.uuid () in
  ( id,
    `Assoc
      [
        ("kind", str "annotation");
        ( "annotation",
          `Assoc
            [
              ("@context", str "http://www.w3.org/ns/anno.jsonld");
              ("type", str "Annotation");
              ("id", str id);
              motivation "linking";
              ("target", str source_resource);
              ("created", str (Ptime.to_rfc3339 ~frac_s:3 (Ptime_clock.now ())));
            ] );
        ("sourceResource", D.descriptor_of source_resource);
      ] )

(* A linking job on the two entity types the Browser registers. *)
let linking =
  D.Mark
    [
      motivation "linking"; ("entityTypes", `List [ str "Person"; str "Place" ]);
    ]

(* A unit's cursor (UnitCursor). *)
let cursor next size found emitted errors =
  `Assoc
    [
      ("next", `Int next);
      ("size", `Int size);
      ("found", `Int found);
      ("emitted", `Int emitted);
      ("errors", `Int errors);
    ]

(* Nothing waits: a claim that takes every job is told so. *)
let nothing_queued w = declined (D.claim (D.worker w "idle") (D.every_job ()))

(* What was asked is not so, and nothing was changed: the job says how it
   stands. *)
let not_so what (answer : D.answer) =
  if not answer.ok then D.refused_with what answer;
  Check.that (what ^ " is not so") (not (D.accepted answer));
  D.job_in answer

(* The job stands as [job] says, and is announced no more than that. *)
let unchanged w reader job =
  let id = D.id_of job in
  Check.equal "the job, which nothing changed" job (D.status_of reader id);
  D.pause ();
  Check.that "no later copy of it is announced"
    (List.for_all
       (fun announced -> revision_of announced <= revision_of job)
       (D.announcements w id))

(* The last attempt at a job that waits, as the job says it. *)
let last_attempt_of job =
  match Protocol.at job [ "lastAttempt"; "attempt" ] with
  | Some (`Int n) -> n
  | _ -> 0

(* What a mark job's holder says of the work, a resource's, and a text's. *)
let counts = `Assoc [ ("found", `Int 4); ("errors", `Int 1) ]

let written =
  `Assoc
    [
      ("truncated", `Bool false);
      ("citations", `Int 12);
      ("citationsDropped", `Int 1);
    ]

let added = `Assoc [ ("anchoredText", str "added") ]

(* A text that a message carries, and no job has room for beside all else it can
   gain by its end. *)
let no_room_for () =
  String.make
    (Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes" - 2_000)
    'x'

(* A report of progress that no job has room for. *)
let too_large percentage =
  `Assoc
    [
      ("percentage", `Int percentage);
      ( "current",
        `Assoc [ ("kind", str "category"); ("value", str (no_room_for ())) ] );
    ]

(* What the record says was made of each. *)
let annotations n = `Assoc [ ("annotations", `Int n) ]

let a_resource () =
  `Assoc
    [ ("resourceId", str (D.resource_id ())); ("resourceName", str "Made") ]
