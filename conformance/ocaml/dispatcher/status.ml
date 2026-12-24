(* Reading jobs. One (JOBS.md § job:status-requested): the job as the queue
   holds it, in every state, a yield job's params without their context, and a
   refusal for a job the dispatcher does not know. The open ones
   (§ job:list-requested): each as its status is answered, oldest first, a
   page at a time, of the knowledge base or of one resource. *)

open Xynolog_conformance
open Support
open Case

(* [status] is a Job in the state [word]: the schema, whose variants are
   closed, says which fields that state has. *)
let is_job what word status =
  Check.equal
    (what ^ "'s refusals as a Job")
    (`List [])
    (`List (List.map str (Protocol.against "Job" status)));
  Check.equal (what ^ "'s state") (str word) (Check.at status [ "status" ])

let unknown w =
  let answer = D.status (D.person w "reader") (Fresh.job_id ()) in
  Check.equal "the reply's channel" (str "job:status-failed")
    (str answer.channel);
  member_is "the reply's message"
    (Some (str (D.refusal_text "job-not-found")))
    (D.message_of answer);
  member_is "the reply's code"
    (Option.map
       (fun code -> str (D.code_word code))
       (D.refusal "job-not-found").code)
    (D.code_of answer)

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

let page jobs ~total ~offset ~limit =
  `Assoc
    [
      ("jobs", `List jobs);
      ("total", `Int total);
      ("offset", `Int offset);
      ("limit", `Int limit);
    ]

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

let lists_open_jobs w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let mark params = mark ~resource_id creator params in
  let listed ~offset ~limit = D.listed ~resource_id creator ~offset ~limit in
  Check.equal "a resource's with no job"
    (page [] ~total:0 ~offset:0 ~limit:200)
    (listed ~offset:0 ~limit:200);
  (* A job of another resource, which no page of this one's has. *)
  ignore (Support.mark creator [ motivation "highlighting" ] : string);
  let assessed = mark [ motivation "assessing" ] in
  Check.equal "the job claimed" (str assessed)
    (str (D.id_of (D.claimed (D.worker w "assessor") [ D.marks "assessing" ])));
  let generated = D.created creator "yield" (D.generation resource_id) in
  let highlighted = mark [ motivation "highlighting" ] in
  is_job "the claimed job" "running" (D.status_of creator assessed);
  is_job "the yield job" "pending" (D.status_of creator generated);
  is_job "the last asked for" "pending" (D.status_of creator highlighted);
  let jobs = in_order creator [ assessed; generated; highlighted ] in
  Check.equal "every open job, each as its status is answered"
    (page jobs ~total:3 ~offset:0 ~limit:200)
    (listed ~offset:0 ~limit:200);
  Check.equal "the first page of two"
    (page [ List.nth jobs 0; List.nth jobs 1 ] ~total:3 ~offset:0 ~limit:2)
    (listed ~offset:0 ~limit:2);
  Check.equal "the second page of two"
    (page [ List.nth jobs 2 ] ~total:3 ~offset:2 ~limit:2)
    (listed ~offset:2 ~limit:2);
  Check.equal "a page past the last"
    (page [] ~total:3 ~offset:3 ~limit:2)
    (listed ~offset:3 ~limit:2);
  (* One that has ended is open no longer. *)
  ignore
    (D.cancel_request creator (`Assoc [ ("jobId", str highlighted) ])
      : D.answer);
  Check.equal "once one has ended"
    (page
       (in_order creator [ assessed; generated ])
       ~total:2 ~offset:0 ~limit:200)
    (listed ~offset:0 ~limit:200)

let lists_every_resource w =
  let creator = D.person w "creator" in
  let ids =
    List.init 3 (fun _ -> Support.mark creator [ motivation "commenting" ])
  in
  (* Nothing in the case ends a job while it reads the pages: each is full but
     the last, and each states the same whole count. *)
  let rec from offset =
    let answer = D.listed creator ~offset ~limit:2 in
    match Check.list answer [ "jobs" ] with
    | [] -> []
    | jobs -> (answer, jobs) :: from (offset + List.length jobs)
  in
  let pages = from 0 in
  let every = List.concat_map snd pages in
  let total = List.length every in
  List.iteri
    (fun i (answer, jobs) ->
      let offset = 2 * i in
      Check.equal "a page's count"
        (`Int (min 2 (total - offset)))
        (`Int (List.length jobs));
      Check.equal "a page" (page jobs ~total ~offset ~limit:2) answer)
    pages;
  Check.equal "the jobs of three resources, among every open job"
    (`List (in_order creator ids))
    (`List
       (List.filter
          (fun job -> List.mem (D.text job [ "metadata"; "id" ]) ids)
          every))

let refuses_a_page_out_of_bounds w =
  let reader = D.person w "reader" in
  List.iter
    (fun (what, members) ->
      Check.equal what (`Int 400)
        (`Int (D.offered reader "job:list-requested" (`Assoc members)).status))
    [
      ("a page of no jobs", [ ("offset", `Int 0); ("limit", `Int 0) ]);
      ("a page of 201", [ ("offset", `Int 0); ("limit", `Int 201) ]);
      ("a page that states no limit", [ ("offset", `Int 0) ]);
      ("a page that states no offset", [ ("limit", `Int 200) ]);
    ]

(* Jobs whose instructions are together more than a bus message may be: their
   page is refused, in the table's words, and half of it is answered. *)
let page_too_large w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let most = Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes" in
  let count = 8 in
  let instructions = String.make ((most / count) + 1) 'i' in
  for _ = 1 to count do
    ignore
      (mark ~resource_id creator
         [ motivation "commenting"; ("instructions", str instructions) ]
        : string)
  done;
  let asked limit =
    D.list creator
      [
        ("resourceId", str resource_id);
        ("offset", `Int 0);
        ("limit", `Int limit);
      ]
  in
  let refused = asked count in
  Check.equal "the reply's channel" (str "job:list-failed")
    (str refused.channel);
  member_is "the reply's code" None (D.code_of refused);
  let said = D.text refused.payload [ "message" ] in
  let bytes =
    match
      Re.exec_opt
        (Re.compile
           (Re.whole_string
              (Boot_refusals.pattern_of
                 ~held:[ ("bytes", Re.group (Re.rep1 Re.digit)) ]
                 (D.refusal "list-too-large").message
                 [ ("maxBodyBytes", string_of_int most) ])))
        said
    with
    | Some found -> int_of_string (Re.Group.get found 1)
    | None -> failwith (said ^ " is not the table's list-too-large")
  in
  Check.that (said ^ ": it is more than a bus message may be") (bytes > most);
  Check.equal "how many half the page has"
    (`Int (count / 2))
    (`Int
       (List.length
          (Check.list
             (Check.at (asked (count / 2)).payload [ "response" ])
             [ "jobs" ])))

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
          "answers a resource's open jobs, each as its status is answered, \
           oldest first, a page at a time with the whole count"
          lists_open_jobs;
        case "answers every resource's open jobs where none is named"
          lists_every_resource;
        case
          "is refused at the gateway's door a page that states no bounds, or \
           none of 1 to 200 jobs"
          refuses_a_page_out_of_bounds;
        case
          "refuses a page larger than a bus message may be, and answers a \
           smaller one"
          page_too_large;
      ]
