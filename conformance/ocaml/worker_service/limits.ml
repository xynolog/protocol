(* The limits a service states of its engines (WORKER-SERVICE.md § Limits): each
   engine with a model is listed at its knowledge base as a worker with what
   that model takes and writes, as its provider states it, and before that is
   known without it. *)

open Xynolog_conformance
open Support
open Case

let yields = [ Dispatcher_world.yields ]

let two_of = function
  | first :: second :: _ -> (first, second)
  | _ -> failwith "the world has fewer than two engines of a provider"

(* A service of two engines, the first two of [engines]: one used for
   highlighting and one for generation. *)
let started (w : W.t) engines =
  let first, second = two_of engines in
  W.start
    ~engines:[ W.entry w first highlighting_only; W.entry w second yields ]
    w

(* What it lists at [kb] once every limit is known. *)
let known kb = workers_in (with_every_limit kb)

let by_model shows =
  `List
    (List.sort
       (fun a b ->
         compare
           (Check.shown (member "model" a))
           (Check.shown (member "model" b)))
       shows)

let every_engine (w : W.t) =
  let first, second = two_of W.ollama_engines in
  let told, tell = Eio.Promise.create () in
  w.ollama.show <- Once (told, w.ollama.show);
  let served = started w W.ollama_engines in
  (* It waits for no provider: its engines are listed without their limits,
     and claim. *)
  Run.eventually "both engines to have claimed" 15.0 (fun () ->
      if Dynarray.length w.own.claims >= 2 then Some () else None);
  Check.equal "its engines, their limits not known"
    (in_no_order
       [ listed ~engine:first highlighting_only; listed ~engine:second yields ])
    (workers_in (Dynarray.get w.own.registrations 0));
  Eio.Promise.resolve tell ();
  let limits = shared context_length in
  Check.equal "its engines, their limits known"
    (in_no_order
       [
         listed ~engine:first ~limits highlighting_only;
         listed ~engine:second ~limits yields;
       ])
    (known w.own);
  (* It asked its provider of each model once, by name. *)
  Check.equal "what it asked of its models' limits"
    (by_model
       [
         `Assoc [ ("model", str first.model) ];
         `Assoc [ ("model", str second.model) ];
       ])
    (by_model (Dynarray.to_list w.ollama.shows));
  (* Each list is said by the agent, of the one client that says them all, and
     each worker claims by one id throughout. *)
  let said = W.emits ~channel:"job:register-workers" served in
  let each what of_list =
    match List.sort_uniq compare (List.map of_list said) with
    | [ one ] -> one
    | several ->
        failwith
          (Printf.sprintf "its lists state %d of %s, not one"
             (List.length several) what)
  in
  Check.equal "who said who works there"
    (str (W.did w.own))
    (each "who says them" (fun (e : W.emitted) -> by_of e.emitted_by));
  ignore
    (each "their client" (fun (e : W.emitted) -> member "client" e.payload)
      : Yojson.Safe.t);
  ignore
    (each "their workers' ids" (fun (e : W.emitted) ->
         `List (List.map (member "id") (Check.list e.payload [ "workers" ])))
      : Yojson.Safe.t);
  Check.equal "the numbers of its lists"
    (`List (List.mapi (fun at _ -> `Int (at + 1)) said))
    (`List (List.map (fun (e : W.emitted) -> member "number" e.payload) said))

(* A job of the engine whose model's limits could not be had: it asks for them
   again, and what it learns is kept, and said. *)
let learned_by_a_job (w : W.t) =
  let engine = List.hd W.ollama_engines in
  w.ollama.show <- Ollama.Refuses 500;
  let served =
    W.start
      ~engines:[ W.entry w engine highlighting_only ]
      ~document:writing_everything w
  in
  failed_to_learn served;
  Check.equal "its engine, its provider refusing"
    (`List [ listed ~engine highlighting_only ])
    (workers_in (Option.get (Dynarray.find_last w.own.registrations)));
  w.ollama.show <- Ollama.Context middling_context_length;
  let finds_nothing name =
    let job = highlighting_job w.own name in
    Ollama.script w.ollama [ answer "[]" ];
    W.announce w.own job;
    ignore (settled served job : Yojson.Safe.t)
  in
  finds_nothing "limits-learned";
  Check.equal "its engine, a job having learned its limits"
    (`List
       [
         listed ~engine
           ~limits:(shared middling_context_length)
           highlighting_only;
       ])
    (known w.own);
  (* What it learned it keeps: the next job asks nothing of them. *)
  w.ollama.show <- Ollama.Context small_context_length;
  let asked = Dynarray.length w.ollama.shows in
  finds_nothing "limits-kept";
  Check.equal "how often it asked of its model's limits" (`Int asked)
    (`Int (Dynarray.length w.ollama.shows))

(* The length the model's own architecture states is none. *)
let a_length_of_none (w : W.t) =
  let first, second = two_of W.ollama_engines in
  w.ollama.show <-
    Ollama.Says
      [
        ("general.architecture", str "standin");
        ("standin.context_length", `Int 0);
        ("standin.vision.context_length", `Int 4096);
      ];
  ignore (started w W.ollama_engines : W.served);
  let limits = shared 4096 in
  Check.equal "its engines"
    (in_no_order
       [
         listed ~engine:first ~limits highlighting_only;
         listed ~engine:second ~limits yields;
       ])
    (known w.own)

let of_anthropic (w : W.t) =
  let first, second = two_of W.anthropic_engines in
  (* The second reads and writes less. *)
  Hashtbl.replace w.anthropic.models second.model
    {
      Anthropic.max_input_tokens = 180_000;
      max_output_tokens = 8192;
      structured_outputs = true;
    };
  ignore (started w W.anthropic_engines : W.served);
  let ceilings input output =
    `Assoc
      [
        ("contextTokens", `Int input);
        ("maxOutputTokens", `Int output);
        ("acceptsTemperature", `Bool false);
      ]
  in
  Check.equal "its engines"
    (in_no_order
       [
         listed ~engine:first
           ~limits:
             (ceilings W.anthropic_model.max_input_tokens
                W.anthropic_model.max_output_tokens)
           highlighting_only;
         listed ~engine:second ~limits:(ceilings 180_000 8192) yields;
       ])
    (known w.own);
  (* Of each model, its ceilings, and nothing else. The two engines ask at
     once, so the two requests come in no fixed order. *)
  Check.equal "what it asked its provider"
    (strs
       (List.sort compare
          [ "GET /v1/models/" ^ first.model; "GET /v1/models/" ^ second.model ]))
    (strs (List.sort compare (anthropic_requests w)))

let each_knowledge_base (w : W.t) =
  let second = W.second w in
  let first, other = two_of W.ollama_engines in
  (* The second knowledge base is offered the first's engine too, after one
     of its own. *)
  let served =
    W.start
      ~engines:[ W.entry w first highlighting_only ]
      ~serving:
        [
          ( second,
            [ W.entry w other highlighting_only; W.entry w first yields ],
            None );
        ]
      w
  in
  let limits = shared context_length in
  Check.equal "its engines here"
    (`List [ listed ~engine:first ~limits highlighting_only ])
    (known w.own);
  Check.equal "its engines there"
    (`List
       [
         listed ~engine:other ~limits highlighting_only;
         listed ~engine:first ~limits yields;
       ])
    (known second);
  let said_by served =
    `List
      (List.sort_uniq compare
         (List.map
            (fun (e : W.emitted) -> by_of e.emitted_by)
            (W.emits ~channel:"job:register-workers" served)))
  in
  Check.equal "who said so here" (strs [ W.did w.own ]) (said_by served);
  Check.equal "who said so there"
    (strs [ W.did second ])
    (said_by (W.at served second))

let tests implementations =
  in_world implementations "limits"
    ~category:[ "the limits a worker states of its engines" ]
    [
      case
        "lists its engines before their providers have said their limits, and \
         claims, and lists them again, in their order and as the same workers, \
         once they have"
        every_engine;
      case
        "keeps and states what a job learns of its model's limits, where they \
         could not be had before"
        learned_by_a_job;
      case
        "takes a context length of 0 as none stated, and the one beside it as \
         the model's"
        a_length_of_none;
      case
        "states, of an Anthropic model, what its provider says it reads and \
         writes, and that it takes no temperature, having asked of each model \
         once and in one request"
        of_anthropic;
      case
        "states at each knowledge base the limits of the engines it runs for \
         that knowledge base alone, in their order there, as the agent there"
        each_knowledge_base;
    ]
