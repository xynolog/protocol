(* What the dispatcher files share: a file's cases run against a dispatcher
   world of their own, and what a case reads of a job. *)

open Xynolog_conformance
module D = Dispatcher_world

(* The end of a case on [w]: its pending jobs cancelled, and the streams it
   opened held to carrying nothing the spec does not allow. *)
let ended w body =
  World.end_case
    ~account:(fun () ->
      "dispatcher output:\n" ^ String.concat "\n" (D.output w))
    ~settle:(fun () ->
      D.clear_pending w;
      World.drain w.world)
    body

(* [cases] against one dispatcher world, under [title]. The world's options
   are [D.start]'s. *)
let with_dispatcher (implementations : Implementations.t) ?timing ?vocabulary
    ?credentials ?env ?proxied title cases =
  let made =
    Suite.world ("dispatcher/" ^ title)
      ~make:(fun () ->
        D.start ~gateway:implementations.gateway
          ~command:implementations.dispatcher ?timing ?vocabulary ?credentials
          ?env ?proxied ())
      ~close:D.close
  in
  List.map
    (fun c ->
      Case.test ~category:[ title ] c (fun () ->
          let w = made () in
          ended w (fun () -> c.run w)))
    cases

(* The retry budget definitions/tables/jobs/budgets.ml gives a job of
   [job_type], which [yields] what it says where it is a yield job. *)
let max_retries ?yields job_type =
  let module Budgets = Xynolog_protocol.Tables.Jobs_budgets in
  match
    List.find_opt
      (fun (row : Budgets.budgets_item) ->
        Budgets.job_type_value row.job_type = job_type
        && Option.map Budgets.yielded_value row.yields = yields)
      (Protocol.tables ()).jobs_budgets.budgets
  with
  | Some row -> `Int row.max_retries
  | None ->
      failwith
        (Printf.sprintf
           "definitions/tables/jobs/budgets.ml gives no budget for %s%s"
           job_type
           (Option.fold ~none:"" ~some:(( ^ ) " of ") yields))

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

let lacks what json path =
  Check.that
    (Printf.sprintf "%s: %s holds %s" what (Check.shown json)
       (String.concat "." path))
    (Protocol.at json path = None)

let str s = `String s
let motivation m = ("motivation", str m)

(* The payload of a request about [job_id]. *)
let named job_id = `Assoc [ ("jobId", str job_id) ]

(* [job] is a Job in the state [word]: the schema, whose variants are closed,
   says which fields that state has. *)
let is_job what word job =
  Check.equal
    (what ^ "'s refusals as a Job")
    (`List [])
    (`List (List.map str (Protocol.against "Job" job)));
  Check.equal (what ^ "'s state") (str word) (Check.at job [ "status" ])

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

(* A mark job of [params], its motivation among them, created by [c] on a
   fresh resource unless [resource_id] names one: its id. *)
let ask_to_mark ?(resource_id = D.resource_id ()) c params =
  D.created ~resource_id c "mark" (`Assoc params)

(* The same, once workers are woken for it: until the dispatcher has looked at
   its resource it is kept back, and no claim is given it. *)
let mark ?resource_id (c : D.client) params =
  let job_id = ask_to_mark ?resource_id c params in
  ignore (D.woken c.dw job_id : Bus_stream.frame);
  job_id

(* A job of [resource_id] that [c] asked for and cancelled as it waited, as
   its status is answered. *)
let cancelled_job ~resource_id c =
  let job_id = mark ~resource_id c [ motivation "commenting" ] in
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request c (named job_id)));
  D.status_of c job_id

(* Whether the dispatcher has written a line that holds each of [texts]. *)
let in_output w texts =
  List.exists
    (fun line ->
      List.for_all (fun text -> Re.execp (Re.compile (Re.str text)) line) texts)
    (D.output w)

let logged w texts =
  Run.eventually
    ("a line of the log with " ^ String.concat " and " texts)
    10.0
    (fun () -> if in_output w texts then Some () else None)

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

let units names = `List (List.map str names)

let sorted = function
  | `List items -> `List (List.sort compare items)
  | other -> failwith (Check.shown other ^ " is not a list")

let shown_member = function Some json -> Check.shown json | None -> "nothing"

(* Fail unless [actual] is [expected]: both nothing, or equal values. *)
let member_is what expected actual =
  if Option.map Check.canonical expected <> Option.map Check.canonical actual
  then
    failwith
      (Printf.sprintf "%s:\nexpected %s\nreceived %s" what
         (shown_member expected) (shown_member actual))

(* Fail unless [answer] declines: nothing is pending that the claim takes. *)
let declined what answer =
  member_is what (Some (str (D.code_word None_pending))) (D.code_of answer)

(* Nothing is pending: a claim that takes every job is told so. *)
let nothing_queued w =
  declined "the code of a claim for every job"
    (D.claim (D.worker w "idle") (D.every_job ()))

(* Wait for [job_id]'s job:conclude, and fail unless it is what the
   registry says job:conclude carries and holds [expected]. *)
let concluded w job_id expected =
  let frame = D.concluded w job_id in
  member_is "what job:conclude's schema says against it" None
    (Option.map str (Protocol.against_channel "job:conclude" frame.payload));
  Check.matching "the job's conclusion" expected frame.payload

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

(* The gateway refused [payload] on [channel] at its door. *)
let refused_at_door c channel payload =
  let reply = D.offered c channel payload in
  Check.equal
    (Printf.sprintf "the gateway's answer to %s: %s" channel
       (Call.shown reply.text))
    (`Int 400) (`Int reply.status)
