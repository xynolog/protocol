(* Reading jobs. One (JOBS.md § job:status-requested): the job as the queue
   holds it, in every state, a yield job's params without their context, and a
   refusal for a job the dispatcher does not know. All of them
   (§ job:list-requested): each as its status is answered, oldest first, a
   page at a time, of the knowledge base or of one resource. *)

open Xynolog_conformance
open Support
open Case

(* [answer] states the code the dispatcher's refusal [name] has, or none. *)
let has_code_of name answer =
  member_is "the reply's code"
    (Option.map (fun code -> str (D.code_word code)) (D.refusal name).code)
    (D.code_of answer)

let unknown w =
  let answer = D.status (D.person w "reader") (Fresh.job_id ()) in
  Check.equal "the reply's channel" (str "job:status-failed")
    (str answer.channel);
  member_is "the reply's message"
    (Some (str (D.refusal_text "job-not-found")))
    (D.message_of answer);
  has_code_of "job-not-found" answer

let every_state w =
  let creator = D.person w "creator" in
  let pending_id = mark creator [ motivation "commenting" ] in
  let pending = D.status_of creator pending_id in
  is_job "the pending status" "pending" pending;
  Check.matching "the pending status's metadata"
    [
      ("id", str pending_id);
      ("type", str "mark");
      ("userId", str creator.did);
      ("revision", `Int 1);
      ("retryCount", `Int 0);
      ("maxRetries", max_retries "mark");
    ]
    (Check.at pending [ "metadata" ]);
  is_time "the pending status's created" pending [ "metadata"; "created" ];
  Check.equal "the pending status's motivation" (str "commenting")
    (Check.at pending [ "params"; "motivation" ]);
  let worker = D.worker w "reporter" in
  let job = D.claimed worker [ D.marks "commenting" ] in
  is_job "the running status" "running" (D.status_of creator pending_id);
  let complete = D.running w in
  D.complete
    ~result:(`Assoc [ ("found", `Int 1); ("persisted", `Int 1) ])
    complete.worker complete.ref;
  is_job "the complete status" "complete"
    (D.until_status creator complete.ref.job_id "completion" "complete");
  D.fail
    ~extra:[ ("failureClass", str "deterministic") ]
    worker (D.ref_of job) "broken";
  let failed = D.until_status creator pending_id "failure" "failed" in
  is_job "the failed status" "failed" failed;
  Check.equal "the failed status's class" (str "deterministic")
    (Check.at failed [ "failureClass" ]);
  Check.equal "the failed status's startedAt, its claim's"
    (Check.at job [ "startedAt" ])
    (Check.at failed [ "startedAt" ]);
  let cancelled_id = mark creator [ motivation "commenting" ] in
  ignore
    (D.cancel_request creator (`Assoc [ ("jobId", str cancelled_id) ])
      : D.answer);
  is_job "the cancelled status" "cancelled" (D.status_of creator cancelled_id)

let yield_without_context w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let pending_id = D.created creator "yield" (D.generation resource_id) in
  let pending = D.status_of creator pending_id in
  is_job "the pending yield job's status" "pending" pending;
  Check.matching "the pending yield job's params"
    [ ("resourceId", str resource_id); ("title", str "A generated resource") ]
    (Check.at pending [ "params" ]);
  lacks "the pending yield job's params" pending [ "params"; "context" ];
  let held = D.claimed (D.worker w "generator") [ D.yields ] in
  Check.that "the claim of a yield job carries its context"
    (Protocol.at held [ "params"; "context" ] <> None);
  let running = D.status_of creator (D.id_of held) in
  is_job "the running yield job's status" "running" running;
  lacks "the running yield job's params" running [ "params"; "context" ]

(* The statuses of [ids], in the order a list gives them: oldest first, and by
   id among equals. *)
let in_order reader ids =
  let created status =
    ( Check.at status [ "metadata"; "created" ],
      Check.at status [ "metadata"; "id" ] )
  in
  List.sort
    (fun a b -> compare (created a) (created b))
    (List.map (D.status_of reader) ids)

let lists_jobs w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let mark params = mark ~resource_id creator params in
  let listed ?after limit = D.listed ~resource_id ?after creator ~limit in
  Check.equal "a resource's with no job"
    (page [] ~total:0 ~limit:200)
    (listed 200);
  (* A job of another resource, which no page of this one's has. *)
  ignore (Support.mark creator [ motivation "highlighting" ] : string);
  let assessed = mark [ motivation "assessing" ] in
  Check.equal "the job claimed" (str assessed)
    (str (D.id_of (D.claimed (D.worker w "assessor") [ D.marks "assessing" ])));
  let generated = D.created creator "yield" (D.generation resource_id) in
  let cancelled = cancelled_job ~resource_id creator in
  let highlighted = mark [ motivation "highlighting" ] in
  is_job "the claimed job" "running" (D.status_of creator assessed);
  is_job "the yield job" "pending" (D.status_of creator generated);
  is_job "the job that has ended" "cancelled" cancelled;
  is_job "the last asked for" "pending" (D.status_of creator highlighted);
  let jobs =
    in_order creator [ assessed; generated; D.id_of cancelled; highlighted ]
  in
  let nth = List.nth jobs in
  Check.equal "every job, each as its status is answered"
    (page jobs ~total:4 ~limit:200)
    (listed 200);
  Check.equal "the first page of three"
    (page [ nth 0; nth 1; nth 2 ] ~next:(place_of (nth 2)) ~total:4 ~limit:3)
    (listed 3);
  Check.equal "the page after it"
    (page [ nth 3 ] ~total:4 ~limit:3)
    (listed ~after:(place_of (nth 2)) 3);
  Check.equal "the page after the last job"
    (page [] ~total:4 ~limit:3)
    (listed ~after:(place_of (nth 3)) 3)

(* The pages of [limit] jobs, each from where the one before says it begins. *)
let rec pages ?resource_id ?after reader ~limit =
  let page = D.listed ?resource_id ?after reader ~limit in
  match Protocol.at page [ "next" ] with
  | Some after -> page :: pages ?resource_id ~after reader ~limit
  | None -> [ page ]

let jobs_of page = Check.list page [ "jobs" ]

(* Nothing in the case makes a job or ends one while it reads the pages. *)
let lists_every_resource w =
  let creator = D.person w "creator" in
  let ids =
    List.init 3 (fun _ -> Support.mark creator [ motivation "commenting" ])
  in
  let pages = pages creator ~limit:2 in
  List.iter
    (fun page ->
      Check.that "a page has no more jobs than were asked for"
        (List.length (jobs_of page) <= 2);
      Check.equal "a page's whole count"
        (Check.at (List.hd pages) [ "total" ])
        (Check.at page [ "total" ]))
    pages;
  let every = List.concat_map jobs_of pages in
  let places = List.map place_of every in
  Check.equal "where each job is: in order, and once"
    (`List (List.sort_uniq compare places))
    (`List places);
  Check.equal "the jobs of three resources, among every job"
    (`List (in_order creator ids))
    (`List (List.filter (fun job -> List.mem (D.id_of job) ids) every))

(* Store an ended job like [job] in the queue's bucket itself, under an id of
   its own and with each value of [changed] at its path: no frame makes a job
   of a moment, or of a size, that a case chooses. *)
let another w ?(changed = []) job =
  let id = Fresh.job_id () in
  let job =
    List.fold_left
      (fun job (path, value) -> Edit.set_at path value job)
      job
      (([ "metadata"; "id" ], str id) :: changed)
  in
  let record =
    `Assoc
      [
        ("job", job); ("lastProgressAt", Check.at job [ "metadata"; "created" ]);
      ]
  in
  Check.equal "what is stored, against its schema" (`List [])
    (`List (List.map str (Protocol.against "JobRecord" record)));
  store w id record;
  job

let by_id_among_equals w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let job = cancelled_job ~resource_id creator in
  let twins = List.init 2 (fun _ -> another w job) in
  Check.equal "the jobs of one moment, a page each"
    (`List
       (List.sort (fun a b -> compare (D.id_of a) (D.id_of b)) (job :: twins)))
    (`List (List.concat_map jobs_of (pages ~resource_id creator ~limit:1)))

let refuses_a_page_out_of_bounds w =
  let reader = D.person w "reader" in
  let created = ("created", str "2026-10-01T00:00:00.000Z") in
  List.iter
    (fun (what, members) ->
      Check.equal what (`Int 400)
        (`Int (D.offered reader "job:list-requested" (`Assoc members)).status))
    [
      ("a page of no jobs", [ ("limit", `Int 0) ]);
      ("a page of 201", [ ("limit", `Int 201) ]);
      ("a page that states no limit", []);
      ( "a page after a place that names no job's id",
        [ ("after", `Assoc [ created ]); ("limit", `Int 200) ] );
      ( "a page after a place that names no moment",
        [
          ("after", `Assoc [ ("id", str (Fresh.job_id ())) ]);
          ("limit", `Int 200);
        ] );
    ]

let most_bytes () = Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes"

(* Eight jobs, each a little over an eighth of what a message may be. *)
let as_many_as_a_message_carries w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let instructions = str (String.make ((most_bytes () / 8) + 1) 'i') in
  let ids =
    List.init 8 (fun _ ->
        mark ~resource_id creator
          [ motivation "commenting"; ("instructions", instructions) ])
  in
  let ids = List.map D.id_of (in_order creator ids) in
  let read = pages ~resource_id creator ~limit:200 in
  Check.equal "the jobs of each page"
    (`List
       [
         `List (List.map str (List.filteri (fun i _ -> i < 7) ids));
         `List [ str (List.nth ids 7) ];
       ])
    (`List
       (List.map
          (fun page ->
            `List (List.map (fun job -> str (D.id_of job)) (jobs_of page)))
          read));
  List.iter
    (fun page ->
      Check.equal "a page's whole count" (`Int 8) (Check.at page [ "total" ]))
    read

let passes_over_one_too_large w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let last = cancelled_job ~resource_id creator in
  let created moment = ([ "metadata"; "created" ], str moment) in
  let first = another w last ~changed:[ created "2026-10-01T00:00:00.001Z" ] in
  ignore
    (another w last
       ~changed:
         [
           created "2026-10-01T00:00:00.002Z";
           ([ "params"; "instructions" ], str (String.make (most_bytes ()) 'i'));
         ]
      : Yojson.Safe.t);
  Check.equal "the jobs before it and after"
    (page [ first; last ] ~total:3 ~limit:200)
    (D.listed ~resource_id creator ~limit:200)

let tests implementations =
  with_dispatcher implementations "job:status-requested"
    [
      case "answers a job it does not know with Job not found" unknown;
      case
        "answers the job as the queue holds it, in every state, with who asked \
         for it and when"
        every_state;
      case "answers a yield job's params without their context"
        yield_without_context;
    ]
  @ with_dispatcher implementations "job:list-requested"
      [
        case
          "answers a resource's jobs, each as its status is answered, one that \
           has ended among them, oldest first, a page at a time from where the \
           one before says, with the whole count"
          lists_jobs;
        case "answers every resource's jobs where none is named"
          lists_every_resource;
        case "orders jobs of one moment by their ids, and pages between them"
          by_id_among_equals;
        case
          "is refused at the gateway's door a page of no jobs, of more than \
           200 or of no stated limit, and one after half a place"
          refuses_a_page_out_of_bounds;
        case "gives as many jobs as a message can carry, and goes on after them"
          as_many_as_a_message_carries;
        case "passes over a job too large for a message, and counts it"
          passes_over_one_too_large;
      ]
