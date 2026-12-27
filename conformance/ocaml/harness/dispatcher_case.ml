(* What a case of a dispatcher's program says and reads, for the suites of both
   its parts: the queue (JOBS.md) and the Steward (STEWARD.md). *)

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
   are [D.start]'s. [suite] is whose cases they are. *)
let with_dispatcher ~suite (implementations : Implementations.t) ?timing
    ?vocabulary ?credentials ?env ?proxied title cases =
  let made =
    Suite.world
      (suite ^ "/" ^ title)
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
        && Option.map Budgets.job_yield_value row.yields = yields)
      (Protocol.tables ()).jobs_budgets.budgets
  with
  | Some row -> `Int row.max_retries
  | None ->
      failwith
        (Printf.sprintf
           "definitions/tables/jobs/budgets.ml gives no budget for %s%s"
           job_type
           (Option.fold ~none:"" ~some:(( ^ ) " of ") yields))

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

(* A mark job of [params], its motivation among them, created by [c] on a
   fresh resource unless [resource_id] names one: its id. *)
let mark ?(resource_id = D.resource_id ()) c params =
  D.created ~resource_id c "mark" (`Assoc params)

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

(* Wait for [job_id]'s job:conclude, and fail unless it is what the
   registry says job:conclude carries and holds [expected]. *)
let concluded w job_id expected =
  let frame = D.concluded w job_id in
  member_is "what job:conclude's schema says against it" None
    (Option.map str (Protocol.against_channel "job:conclude" frame.payload));
  Check.matching "the job's conclusion" expected frame.payload

(* The gateway refused [payload] on [channel] at its door. *)
let refused_at_door c channel payload =
  let reply = D.offered c channel payload in
  Check.equal
    (Printf.sprintf "the gateway's answer to %s: %s" channel
       (Call.shown reply.text))
    (`Int 400) (`Int reply.status)
