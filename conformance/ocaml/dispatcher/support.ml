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

(* A job of [resource_id] that [c] asked for and cancelled as it waited, as
   its status is answered. *)
let cancelled_job ~resource_id c =
  let job_id = mark ~resource_id c [ motivation "commenting" ] in
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request c (named job_id)));
  D.status_of c job_id

(* A job for the text of a PDF of the resource [resource_id], as a job:create
   says it. [extra] is over its params. *)
let for_a_text ?extra resource_id =
  `Assoc
    [
      ("jobType", str "yield");
      ("resourceId", str resource_id);
      ("params", D.text_of_a_pdf ?extra ());
    ]

(* What a rule says of the job it asks for, for the text of [resource_id]: its
   id. *)
let rules_id resource_id =
  Rule_jobs.derived ~resource_id
    ~checksum:(D.text (D.text_of_a_pdf ()) [ "contentChecksum" ])
    1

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
  Check.equal "the job the queue has" (str job_id) (str (D.job_id_of answer));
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

(* Nothing is pending: a claim that takes every job is told so. *)
let nothing_queued w =
  declined "the code of a claim for every job"
    (D.claim (D.worker w "idle") (D.every_job ()))

(* Fail unless the dispatcher concluded [job_id] with no job:conclude. *)
let unconcluded w job_id =
  D.settle ();
  Check.equal
    ("the conclusions of " ^ job_id)
    (`List [])
    (`List
       (List.map
          (fun (f : Bus_stream.frame) -> f.payload)
          (D.conclusions w job_id)))
