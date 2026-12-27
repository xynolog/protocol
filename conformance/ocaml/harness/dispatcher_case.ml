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

(* What the dispatcher's refusal [name]
   (definitions/tables/dispatcher/messages.ml) carries: its words, filled from
   [fill], and its code where it has one. *)
let refused_as ?fill name =
  [ ("message", str (D.refusal_text ?fill name)) ]
  @
  match (D.refusal name).code with
  | Some code -> [ ("code", str (D.code_word code)) ]
  | None -> []

(* Fail unless [answer], to [operation], is the refusal [name]. *)
let refused ?fill operation name (answer : D.answer) =
  Check.equal
    (Printf.sprintf "the channel %s is answered on" operation)
    (str (Protocol.operation_for operation).failure)
    (str answer.channel);
  let without_who = function
    | `Assoc members -> `Assoc (List.remove_assoc "_userId" members)
    | other -> other
  in
  Check.equal
    ("the refusal of " ^ operation)
    (`Assoc (refused_as ?fill name))
    (without_who answer.payload)

(* Fail unless [answer] declines: nothing waits that the claim takes. *)
let declined (answer : D.answer) = refused "job:claim" "none-pending" answer

(* The types of the events that the log of [job]'s resource has of it, in its
   order. *)
let event_types w job = List.map fst (D.log_of w job)

let log_is w job types =
  Check.equal
    ("the log's events of " ^ D.id_of job)
    (units types)
    (units (event_types w job))

(* The last of them is a [type_], and says [expected] among what it says. *)
let last_event w job type_ expected =
  match List.rev (D.log_of w job) with
  | (last, said) :: _ ->
      Check.equal
        ("the log's last event of " ^ D.id_of job)
        (str type_) (str last);
      Check.matching ("the " ^ type_) expected said
  | [] -> failwith ("the log has no event of " ^ D.id_of job)

(* The gateway refused [payload] on [channel] at its door. *)
let refused_at_door c channel payload =
  let reply = D.offered c channel payload in
  Check.equal
    (Printf.sprintf "the gateway's answer to %s: %s" channel
       (Call.shown reply.text))
    (`Int 400) (`Int reply.status)
