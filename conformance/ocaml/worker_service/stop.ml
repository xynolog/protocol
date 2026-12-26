(* Stopping (WORKER-SERVICE.md § Stopping): what a worker does on SIGTERM, idle
   and while it holds a job; and that it goes on after a claim that is
   refused. *)

open Xynolog_conformance
open Support
open Case

let claimed ?(times = 1) (w : W.t) =
  Run.eventually (Printf.sprintf "claim %d" times) 15.0 (fun () ->
      if Dynarray.length w.own.claims >= times then Some () else None)

(* What a service stopped by SIGTERM said there after [said] things: that its
   workers take no job, once, and nothing else. *)
let takes_none_now (w : W.t) served said =
  Check.equal "what it said on the bus after SIGTERM"
    (strs [ "job:register-workers" ])
    (strs
       (List.map
          (fun (e : W.emitted) -> e.channel)
          (List.filteri (fun at _ -> at >= said) (W.emits served))));
  let ids registration =
    List.filter_map
      (fun worker ->
        match member "id" worker with
        | `Null -> None
        | id -> Some (id, `Assoc (List.remove_assoc "id" (W.members_of worker))))
      (Check.list registration [ "workers" ])
  in
  let before, last =
    match List.rev (Dynarray.to_list w.own.registrations) with
    | last :: before :: _ -> (before, last)
    | _ -> failwith "it said once or never who works there"
  in
  Check.equal "the workers it lists as ones that take a job" (`List [])
    (`List (List.map fst (ids last)));
  (* They are there to be seen all the same, as they were. *)
  Check.equal "the workers it lists"
    (`List (List.map snd (ids before)))
    (member "workers" last)

let idle (w : W.t) =
  let told, tell = Eio.Promise.create () in
  w.ollama.show <- Once (told, w.ollama.show);
  let served = W.start w in
  claimed w;
  (* It lists its workers again once its model's limits are known, and the
     claim that earns is the last of what it says. *)
  Eio.Promise.resolve tell ();
  claimed ~times:2 w;
  let said = List.length (W.emits served) in
  Check.equal "its exit code" (`Int 0) (stopped served);
  takes_none_now w served said;
  Check.that "it answers /health no more"
    (Option.is_none (Worker_service.http served.worker "GET" "/health"))

let holding (w : W.t) =
  let job = highlighting_job w.own "stopped" in
  (* The model never answers: the worker holds the job when it is told to
     stop. *)
  Ollama.script w.ollama [ Hold ];
  let served = W.start w in
  Ollama.asked w.ollama 1;
  stopped_holding served job;
  (* Having given the job back, it claims no other. *)
  Check.equal "its claims" (`Int 1)
    (`Int (List.length (W.emits ~channel:"job:claim" served)))

(* The upload of what the job made is under way when the service is told to
   stop: the resource is on the record whatever the service does, so it waits
   for the answer and says that the job is done. *)
let uploading (w : W.t) =
  let job = yield_job w.own ~source:case_source (params "yield-markdown") in
  Ollama.script w.ollama
    [ answer (Printf.sprintf "[[%s: It was never built]]." case_source) ];
  let sent, send = Eio.Promise.create () in
  let answered, answer_it = Eio.Promise.create () in
  w.own.world.archivist.mode.once_uploaded <-
    Some
      (fun _ ->
        Eio.Promise.resolve send ();
        Eio.Promise.await answered);
  let served = W.start w in
  Eio.Promise.await sent;
  let code, () =
    Eio.Fiber.pair
      (fun () -> stopped served)
      (fun () ->
        Run.eventually "it to have said that it takes no more" 15.0 (fun () ->
            Option.bind (Dynarray.find_last w.own.registrations)
              (fun registration ->
                if
                  List.for_all
                    (fun worker -> member "id" worker = `Null)
                    (Check.list registration [ "workers" ])
                then Some ()
                else None));
        Eio.Promise.resolve answer_it ())
  in
  Check.equal "its exit code" (`Int 0) code;
  ignore (upload_of w : Archivist_standin.upload);
  (* What it wrote cites its source once, and there was no time to say so. *)
  expect_commits_count w 0;
  Check.equal "what it said of how its attempt ended"
    (`List
       [
         `Assoc
           (done_with job
           :: W.members_of (generated job ~dropped:1 ~truncated:false));
       ])
    (`List (W.payloads served "job:settle"))

let refused_otherwise (w : W.t) =
  let served = W.start w in
  claimed w;
  w.own.hooks <-
    {
      w.own.hooks with
      claim =
        Some
          (fun () ->
            Some (Some "peer-unavailable", "The queue cannot be reached"));
    };
  let job = highlighting_job w.own "refused-claim" in
  W.announce w.own job;
  Run.eventually "the refusal in its log" 15.0 (fun () ->
      if kb_logged served "claim-declined" <> [] then Some () else None);
  (* It is still up, and claims again. *)
  Check.equal "the state of its knowledge base" (str "working")
    (member "state" (List.hd (knowledge_bases_of (health served.worker))));
  w.own.hooks <- W.no_hooks;
  Ollama.script w.ollama [ answer "[]" ];
  W.announce w.own job;
  ignore (settled served job : Yojson.Safe.t)

let tests implementations =
  in_world implementations "stop" ~category:[ "a worker that stops" ]
    [
      case
        "exits 0 on SIGTERM when it holds nothing, having said that its \
         workers take no job now, and nothing more, and answers /health no \
         more"
        idle;
      case
        "gives back the job it holds before it exits 0 on SIGTERM, having said \
         first that it takes no other"
        holding;
      case
        "finishes a job whose upload is under way when it is told to stop, and \
         exits 0"
        uploading;
      case "goes on claiming after a claim that is refused" refused_otherwise;
    ]
