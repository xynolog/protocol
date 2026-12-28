(* What the worker-service files share: a file's world, the text their jobs are
   about, the requests definitions/tables/worker/prompt_cases.ml states a
   worker makes of its provider, the words
   definitions/tables/worker/messages.ml states it says, and the reading of a
   job's messages off a worker's transcript. *)

open Xynolog_conformance
module W = Worker_service_world
module P = Xynolog_protocol.Tables.Worker_prompt_cases
module M = Xynolog_protocol.Tables.Worker_messages
module S = Xynolog_protocol.Tables.Service_telemetry_messages
module K = Xynolog_protocol.Tables.Inference_provider_keys

let str s = `String s
let strs items = `List (List.map str items)
let member = Yojson.Safe.Util.member
let text_of json = Yojson.Safe.Util.to_string json

(* [cases] against one worker world, under [category]: the file's, made by
   its first case. A case fails, whatever it was about, if a worker asked a
   gateway for something it refused, unless [allow_refused]. *)
let in_world ?allow_refused implementations file =
  let made =
    Suite.world ("worker-service/" ^ file)
      ~make:(fun () -> W.create implementations)
      ~close:W.close
  in
  fun ~category cases ->
    List.map
      (fun (c : W.t Case.t) ->
        Case.test ~category c (fun () ->
            let w = made () in
            W.end_case ?allow_refused w (fun () -> c.run w)))
      cases

(* ── The texts the jobs are about ───────────────────────────────────── *)

(* The text the short jobs are about: three paragraphs, 391 characters,
   every one of the Basic Multilingual Plane. It has a dash and an accented
   letter ahead of most of its spans, so an offset counted in bytes is not
   an offset counted in code points; one name three times, so a span must be
   told from its repeats; and a final line end, which a prompt does not
   carry. *)
let text =
  "Ada Lovelace published the first program in 1843 \u{2014} a method for \
   computing Bernoulli numbers on the Analytical Engine.\n\n\
   Charles Babbage designed the engine in London, but it was never built. \
   Lovelace argued that the engine could manipulate symbols as well as \
   numbers; nobody tested that claim for a century.\n\n\
   The program was na\u{00ef}ve by later standards, and London ignored it. \
   London was wrong.\n"

(* The text's length in code points, which is what a worker counts. *)
let code_points s =
  let rec count at n =
    if at >= String.length s then n
    else
      count (at + Uchar.utf_decode_length (String.get_utf_8_uchar s at)) (n + 1)
  in
  count 0 0

(* The text of [s] from code point [start] up to code point [stop], as a
   selector counts them. *)
let code_point_slice s start stop =
  let rec offset at n =
    if n = 0 then at
    else
      offset (at + Uchar.utf_decode_length (String.get_utf_8_uchar s at)) (n - 1)
  in
  let from = offset 0 start in
  String.sub s from (offset from (stop - start) - from)

(* A text too long for one request of a model with a small window: eight
   paragraphs of six sentences, 3847 characters, each sentence naming a
   marker no other names. *)
let long_text =
  String.concat "\n\n"
    (List.init 8 (fun p ->
         String.concat " "
           (List.init 6 (fun s ->
                Printf.sprintf
                  "Paragraph %d, sentence %d: the survey party recorded marker \
                   %d beside the Rh\u{00f4}ne."
                  (p + 1) (s + 1)
                  (((p + 1) * 100) + s + 1)))))
  ^ "\n"

(* A context length small enough that [long_text] is cut into pieces. *)
let small_context_length = 1200

(* A context length at which a linking job and a tagging job each cut
   [long_text] into two pieces. *)
let middling_context_length = 2400

(* The context length the stand-in Ollama reports unless a case sets
   another. *)
let context_length = 8192

(* The sizes, in tokens, a job asked with no more than its motivation, its
   entity types or its categories cuts [text] at in that window: what its
   units' cursors state. *)
let highlighting_piece = 2641
let linking_piece = 2658
let claim_piece = 2621
let evidence_piece = 2618

(* The size a highlighting job cuts a text too long for one request at in a
   window of [small_context_length], its provider reporting no usage. *)
let small_highlighting_piece = 311

(* ── The worker's health ─────────────────────────────────────────────── *)

(* The worker's health: answered 200, as JSON, and held to the spec's
   WorkerHealth before a case reads it. *)
let health (worker : Worker_service.t) =
  match Worker_service.http worker "GET" "/health" with
  | None -> failwith "the worker's health did not answer"
  | Some reply -> (
      Check.equal "its health's status" (`Int 200) (`Int reply.status);
      Check.that "its health is JSON"
        (match Http.Header.get reply.headers "content-type" with
        | Some t -> String.starts_with ~prefix:"application/json" t
        | None -> false);
      let json = Option.get reply.json in
      match Protocol.refusals (Protocol.service_schema "WorkerHealth") json with
      | [] -> json
      | refusals ->
          failwith
            ("the worker's health answer is no WorkerHealth: "
            ^ String.concat "; " refusals))

let knowledge_bases_of health = Check.list health [ "knowledgeBases" ]

(* What an engine that takes [jobs] says of itself in the worker's health when
   it has done nothing, after [which] engine it is. *)
let idle which jobs =
  `Assoc
    (which
    @ [
        ("jobs", jobs);
        ("lastQueuedEventAt", `Null);
        ("lastClaimAt", `Null);
        ("lastFinishedAt", `Null);
        ("lastActivityAt", `Null);
        ("activeJob", `Null);
        ("jobsCompleted", `Int 0);
      ])

(* That of [engine], and that of one that reads files, which is no provider's
   and no model. *)
let idle_engine (engine : W.engine) jobs =
  idle
    [
      ( "engine",
        `Assoc
          [ ("provider", str engine.provider); ("model", str engine.model) ] );
    ]
    jobs

let idle_reader jobs = idle [] jobs

(* ── Who works there ─────────────────────────────────────────────────── *)

(* A worker as it is listed, but for the id it claims by: what it takes, and
   the engine it does it with and that engine's limits, where it has them. *)
let listed ?engine ?limits accepts =
  `Assoc
    ([ ("accepts", `List accepts) ]
    @ (match engine with
      | Some (engine : W.engine) ->
          [
            ( "engine",
              `Assoc
                [
                  ("provider", str engine.provider); ("model", str engine.model);
                ] );
          ]
      | None -> [])
    @ match limits with Some limits -> [ ("limits", limits) ] | None -> [])

(* Workers that are listed: in what order says nothing, so here they are in
   that of their own text. *)
let in_no_order workers =
  let text worker = Check.canonical worker in
  `List (List.sort (fun one other -> compare (text one) (text other)) workers)

(* The workers [registration] lists, each without the id it claims by: every
   one states one, and no two the same. *)
let workers_in registration =
  let workers = Check.list registration [ "workers" ] in
  let ids = List.map (fun worker -> text_of (member "id" worker)) workers in
  Check.equal "how many workers its ids tell apart"
    (`Int (List.length ids))
    (`Int (List.length (List.sort_uniq compare ids)));
  in_no_order
    (List.map
       (fun worker -> `Assoc (List.remove_assoc "id" (W.members_of worker)))
       workers)

(* The last word at [kb] of who works there, once it states the limits of every
   engine that has a model. *)
let with_every_limit (kb : W.kb) =
  Run.eventually
    ("every engine's limits to be listed at " ^ W.domain kb)
    15.0
    (fun () ->
      Option.bind (Dynarray.find_last kb.registrations) (fun registration ->
          if
            List.for_all
              (fun worker ->
                member "engine" worker = `Null
                || member "limits" worker <> `Null)
              (Check.list registration [ "workers" ])
          then Some registration
          else None))

(* A window of [context_tokens], as an Ollama model's is stated: one window,
   shared by what goes in and what comes out. *)
let shared context_tokens =
  `Assoc
    [
      ("contextTokens", `Int context_tokens);
      ("maxOutputTokens", `Int context_tokens);
      ("acceptsTemperature", `Bool true);
    ]

(* ── What a worker asks its model ───────────────────────────────────── *)

(* The model of the world's first Ollama engine: the one a worker runs when
   a case names no engines. *)
let model = (List.hd W.ollama_engines).model

(* The case [name] of definitions/tables/worker/prompt_cases.ml. *)
let prompt_case name =
  match
    List.find_opt
      (function P.Mark { name = n; _ } | P.Yield { name = n; _ } -> n = name)
      (Protocol.tables ()).worker_prompt_cases.cases
  with
  | Some case -> case
  | None ->
      failwith ("definitions/tables/worker/prompt_cases.ml has no case " ^ name)

(* The prompt of the case [name]: what a worker sends its model. *)
let prompt name =
  match prompt_case name with
  | Mark { prompt; _ } | Yield { prompt; _ } -> prompt

(* The parameters of the case [name]'s job, with the tag schema a tagging
   job is handed beside them. *)
let params name =
  match prompt_case name with
  | Mark { params = `Assoc members; schema = Some schema; _ } ->
      `Assoc (members @ [ ("schema", schema) ])
  | Mark { params; _ } | Yield { params; _ } -> params

let requests name =
  match prompt_case name with
  | Mark { requests; _ } | Yield { requests; _ } -> requests

(* What a detection asks the model to answer in: an array of the element
   definitions/tables/worker/answer_formats.ml states for [name], written as it
   is there. *)
let answer_format name =
  match Protocol.json_of "worker/answer-formats.json" with
  | Some formats -> (
      match
        List.find_opt
          (fun row -> member "name" row = str name)
          (Check.list formats [ "formats" ])
      with
      | Some row ->
          `Assoc [ ("type", str "array"); ("items", member "element" row) ]
      | None ->
          failwith
            ("definitions/tables/worker/answer_formats.ml has no format " ^ name)
      )
  | None -> failwith "specs/src has no worker/answer-formats.json"

(* What the case [name] asks the model to answer in: none for a yield
   job's. *)
let format_of name =
  match prompt_case name with
  | Mark { asks; _ } -> Some (answer_format asks)
  | Yield _ -> None

(* The options of the case [name]'s request of an Ollama whose window is
   [context_length]. *)
let ollama_options ~context_length name =
  match
    List.find_map
      (function
        | P.Ollama { context_length = window; options; _ }
          when window = context_length ->
            Some options
        | _ -> None)
      (requests name)
  with
  | Some options ->
      `Assoc
        [
          ("num_predict", `Int options.num_predict);
          ("num_ctx", `Int options.num_ctx);
          ("temperature", `Float options.temperature);
        ]
  | None ->
      failwith
        (Printf.sprintf
           "definitions/tables/worker/prompt_cases.ml's %s states no request \
            of an Ollama of context length %d"
           name context_length)

(* The request a worker makes of its Ollama for the case [name]: nothing
   more, and nothing less. *)
let generation ?(context_length = context_length) model name =
  `Assoc
    ([
       ("model", str model);
       ("prompt", str (prompt name));
       ("stream", `Bool false);
       ("think", `Bool false);
       ("options", ollama_options ~context_length name);
     ]
    @
    match format_of name with
    | Some format -> [ ("format", format) ]
    | None -> [])

(* Hold what the Ollama was asked to [expected], request by request. The
   prompt is compared first and apart, so a difference reads as text. *)
let expect_generations (ollama : Ollama.t) expected =
  let asked = List.map fst (Dynarray.to_list ollama.generations) in
  Check.equal "the prompts its model was sent"
    (`List (List.map (fun e -> member "prompt" e) expected))
    (`List (List.map (fun g -> member "prompt" g) asked));
  Check.equal "what its model was asked" (`List expected) (`List asked)

let expect_generations_count (w : W.t) n =
  Check.equal "the generations its model was asked for" (`Int n)
    (`Int (Dynarray.length w.ollama.generations))

(* Hold what a worker asked of its Ollama's limits to a request for each of
   [models], in the order asked. *)
let expect_shows (w : W.t) models =
  Check.equal "what it asked of its model's limits"
    (`List (List.map (fun m -> `Assoc [ ("model", str m) ]) models))
    (`List (Dynarray.to_list w.ollama.shows))

(* The request the case [name] states a worker makes of an Anthropic model
   of [facts]: the row of its requests for that model's two ceilings, and
   streamed or not as [stream] says. *)
let anthropic_request ?(facts = W.anthropic_model) ?stream name =
  match
    List.find_map
      (function
        | P.Anthropic row
          when row.max_input_tokens = facts.max_input_tokens
               && row.max_output_tokens = facts.max_output_tokens
               && (stream = None || stream = Some row.stream) ->
            Some row
        | _ -> None)
      (requests name)
  with
  | Some row -> row
  | None ->
      failwith
        (Printf.sprintf
           "definitions/tables/worker/prompt_cases.ml's %s states no request \
            of an Anthropic model that reads %d tokens and writes %d"
           name facts.max_input_tokens facts.max_output_tokens)

(* What a detection asks of a model the stand-in Anthropic describes as it
   does unless a case says otherwise: the tokens of answer the highlighting
   case states. *)
let anthropic_output () = (anthropic_request "highlighting").max_tokens

(* The size, in tokens, a detection on that model cuts its text at: what its
   unit's cursor states. *)
let anthropic_piece = 5333

(* The request a worker makes of Anthropic for the case [name], on a model
   of [facts]: nothing more, and nothing less. A detection asks for its
   answer format when the model answers in a schema. *)
let message ?(facts = W.anthropic_model) ?stream model name =
  let row = anthropic_request ~facts ?stream name in
  `Assoc
    ([ ("model", str model); ("max_tokens", `Int row.max_tokens) ]
    @ (if row.stream then [ ("stream", `Bool true) ] else [])
    @ [
        ( "messages",
          `List
            [ `Assoc [ ("role", str "user"); ("content", str (prompt name)) ] ]
        );
      ]
    @
    match format_of name with
    | Some schema when facts.structured_outputs ->
        [
          ( "output_config",
            `Assoc
              [
                ( "format",
                  `Assoc [ ("type", str "json_schema"); ("schema", schema) ] );
              ] );
        ]
    | _ -> [])

(* What the worker asked the stand-in Anthropic to generate, request by
   request. *)
let generation_bodies (anthropic : Anthropic.t) =
  List.map
    (fun (r : Anthropic.request) ->
      match r.body with
      | Some body -> body
      | None ->
          failwith
            (Printf.sprintf "it asked its model to generate with no body: %s %s"
               r.meth r.path))
    (Dynarray.to_list anthropic.generations)

(* Hold what Anthropic was asked to [expected], request by request. What was
   said to the model is compared first and apart, so a difference reads as
   text. *)
let expect_messages (anthropic : Anthropic.t) expected =
  let asked = generation_bodies anthropic in
  Check.equal "what was said to its model"
    (`List (List.map (fun e -> member "messages" e) expected))
    (`List (List.map (fun g -> member "messages" g) asked));
  Check.equal "what its model was asked" (`List expected) (`List asked)

(* What the worker asked the stand-in Anthropic, request by request: each
   its method and its path. *)
let anthropic_requests (w : W.t) =
  List.map
    (fun (r : Anthropic.request) -> r.meth ^ " " ^ r.path)
    (Dynarray.to_list w.anthropic.requests)

(* What a model says when it proposes [items]: their array, as JSON. *)
let proposing items = Yojson.Safe.to_string (`List items)

(* A stand-in Ollama's answer of [response], its model done. *)
let answer response = Ollama.Answer { response; stop = Done; usage = None }

(* A stand-in Ollama's answer of [response], its model cut off. *)
let cut_off response = Ollama.Answer { response; stop = Cut_off; usage = None }

(* A stand-in Ollama's answer that proposes [items]. *)
let proposed items = answer (proposing items)

(* A proposal of the span [text], with nothing said of it. *)
let exact text = `Assoc [ ("exact", str text) ]

(* A proposal of marker [n] of [long_text]. *)
let marker n = exact (Printf.sprintf "marker %d" n)

(* A stand-in Ollama's answer that proposes each marker of [markers]. *)
let finding markers = proposed (List.map marker markers)

(* A proposal of a mention of the entity type [kind]. *)
let mention ?prefix ?suffix text kind =
  `Assoc
    ([ ("exact", str text); ("entityType", str kind) ]
    @ (match prefix with Some p -> [ ("prefix", str p) ] | None -> [])
    @ match suffix with Some s -> [ ("suffix", str s) ] | None -> [])

(* A stand-in Ollama's answer to a count: the one element a count is asked
   for. *)
let counting n = proposed [ `Assoc [ ("count", `Int n) ] ]

(* Have the stand-in Ollama answer by which model asked, as engines that work
   at once need: [model] finds the first program, any other Charles
   Babbage. *)
let answer_by_model (w : W.t) =
  w.ollama.choose <-
    Some
      (fun body ->
        Some
          (proposed
             [
               exact
                 (if member "model" body = str model then "the first program"
                  else "Charles Babbage");
             ]))

(* ── What a worker logs ─────────────────────────────────────────────── *)

let messages () = (Protocol.tables ()).worker_messages

(* What a worker's log says of a knowledge base it serves, as
   definitions/tables/worker/messages.ml's [logged] row [name] states it. *)
let kb_log name =
  match
    List.find_opt
      (fun (row : M.smelter_messages_logged_item) -> row.name = name)
      (messages ()).logged
  with
  | Some row -> row.message
  | None ->
      failwith
        ("definitions/tables/worker/messages.ml states no logged message "
       ^ name)

(* The lines of a worker's log, written in the json form, whose message is
   [message]: each the one JSON object it is, its facts members of it. *)
let logged lines message =
  List.filter_map
    (fun line ->
      match Yojson.Safe.from_string line with
      | `Assoc _ as entry when member "message" entry = str message ->
          Some entry
      | _ -> None
      | exception Yojson.Json_error _ -> None)
    lines

(* The lines the worker's log wrote of a knowledge base, as
   definitions/tables/worker/messages.ml's [logged] row [name] states it. *)
let kb_logged (served : W.served) name =
  logged (Worker_service.stdout served.worker) (kb_log name)

(* A document of a service whose log is to say everything it can. *)
let writing_everything = Edit.set_at [ "logLevel" ] (str "debug")

(* Wait until the service, [writing_everything], has failed to learn a model's
   limits. *)
let failed_to_learn (served : W.served) =
  Run.eventually "it to have failed to learn its model's limits" 30.0 (fun () ->
      match kb_logged served "limits-unlearned" with
      | [] -> None
      | _ :: _ -> Some ())

(* ── What a worker commits ──────────────────────────────────────────── *)

let is_instant text =
  Check.matches_re {|^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$|} text
  && Result.is_ok (Ptime.of_rfc3339 text)

(* The annotations of a batch, each with a created that is an instant, and
   that member taken away: when is the worker's own. *)
let without_created annotations =
  match annotations with
  | `List items ->
      `List
        (List.map
           (function
             | `Assoc members as annotation ->
                 (match List.assoc_opt "created" members with
                 | Some (`String created) when is_instant created -> ()
                 | _ ->
                     failwith
                       ("an annotation whose created is no instant: "
                      ^ Check.shown annotation));
                 `Assoc (List.remove_assoc "created" members)
             | other -> failwith ("not an annotation: " ^ Check.shown other))
           items)
  | other -> failwith ("not a batch of annotations: " ^ Check.shown other)

(* An annotation on a span of text, as a worker commits one: without
   created. It names nobody, for who it is by is the record's to say, and
   nothing it was made with, which the commit says. *)
let text_annotation ?prefix ?suffix ?body resource_id motivation id ~start ~stop
    exact =
  `Assoc
    ([
       ("@context", str "http://www.w3.org/ns/anno.jsonld");
       ("type", str "Annotation");
       ("id", str id);
       ("motivation", str motivation);
       ( "target",
         `Assoc
           [
             ("type", str "SpecificResource");
             ("source", str resource_id);
             ( "selector",
               `List
                 [
                   `Assoc
                     [
                       ("type", str "TextPositionSelector");
                       ("start", `Int start);
                       ("end", `Int stop);
                     ];
                   `Assoc
                     ([
                        ("type", str "TextQuoteSelector"); ("exact", str exact);
                      ]
                     @ (match prefix with
                       | Some p -> [ ("prefix", str p) ]
                       | None -> [])
                     @
                     match suffix with
                     | Some s -> [ ("suffix", str s) ]
                     | None -> []);
                 ] );
           ] );
     ]
    @ match body with Some b -> [ ("body", b) ] | None -> [])

(* The highlight of marker [n] in [long_text], at [start]. What stands
   before and after a marker is the same for every sentence but a
   paragraph's first, which follows a paragraph break; none of the markers
   the cases use is in a paragraph's last sentence. *)
let marker_highlight resource_id id n start =
  let exact = Printf.sprintf "marker %d" n in
  let paragraph = n / 100 and sentence = n mod 100 in
  let before =
    if sentence = 1 then "beside the Rh\u{00f4}ne.\n\n"
    else "beside the Rh\u{00f4}ne. "
  in
  text_annotation resource_id "highlighting" id ~start
    ~stop:(start + String.length exact)
    ~prefix:
      (Printf.sprintf "%sParagraph %d, sentence %d: the survey party recorded "
         before paragraph sentence)
    ~suffix:
      (Printf.sprintf
         " beside the Rh\u{00f4}ne. Paragraph %d, sentence %d: the survey \
          party recorded"
         paragraph (sentence + 1))
    exact

(* ── A job's messages ───────────────────────────────────────────────── *)

(* What everything a worker says of [job] names. *)
let identity_members (job : W.job) =
  [ ("jobId", str job.id); ("attempt", `Int job.attempt) ]

(* What it says of [job], with [members] beside that. *)
let identified job members = `Assoc (identity_members job @ members)

(* What a message of [job] says the job is done with, on [engine]: a member of
   each commit and of its end, where [settled] holds it. *)
let done_with ?engine job = ("instrument", W.instrument ?engine job)

(* A progress report of [job]. *)
let report ?(extra = []) job percentage message =
  identified job
    [
      ( "progress",
        `Assoc
          ([ ("percentage", `Int percentage); ("message", message) ] @ extra) );
    ]

let code ?(members = []) name = `Assoc (("code", str name) :: members)

(* Hold the progress reports of [job] to [expected]: every one, each as
   often as it was said, in no order. *)
let expect_progress served (job : W.job) expected =
  Check.equal "its progress reports"
    (`List (W.sorted_progress expected))
    (`List (W.progress served job.id))

(* Hold that the job says [said] again while it waits for an answer, and not
   before the time between two reports has passed [since] it began to wait. *)
let expect_said_again served ~since said =
  let every =
    float_of_int (Protocol.client_timing "inferenceHeartbeatMs") /. 1000.
  in
  ignore
    (W.emitted ~count:2 ~timeout:(every +. 5.)
       ~matches:(fun e -> Check.canonical e.payload = Check.canonical said)
       served "job:report-progress"
      : W.emitted);
  let waited = Run.steady () -. since in
  Check.that
    (Printf.sprintf "it said so again %.1f s after it began to wait" waited)
    (waited >= every -. 0.5)

let about_job (job : W.job) (e : W.emitted) =
  member "jobId" e.payload = str job.id

(* Wait until the worker has said that its attempt at [job] ended as [outcome],
   and has claimed again: the end is a worker's last word on a job, and the
   claim after it is what shows the worker went on. It said that once, and no
   other end. The end's payload, less what it says the job was done with, which
   [done_with] is given, as is what each of its commits says. *)
let settled_with done_with ?(outcome = "completed") served job =
  let settle = W.emitted ~matches:(about_job job) served "job:settle" in
  Client_proxy.until ~timeout:20.0 served.W.proxy "the claim after the end"
    (fun () ->
      if
        List.exists
          (fun (e : W.emitted) ->
            e.status <> None && e.arrived > settle.arrived)
          (W.emits ~channel:"job:claim" served)
      then Some ()
      else None);
  let name = "instrument" in
  let says (e : W.emitted) =
    done_with
      (Printf.sprintf "what its %s says %s was done with" e.channel job.id)
      (member name e.payload)
  in
  List.iter
    (fun (e : W.emitted) -> if about_job job e then says e)
    (W.emits ~channel:"mark:commit" served @ [ settle ]);
  Check.equal "how often it said that its attempt was over" (`Int 1)
    (`Int
       (List.length
          (List.filter (about_job job) (W.emits ~channel:"job:settle" served))));
  Check.equal "how its attempt ended" (str outcome)
    (member "outcome" settle.payload);
  `Assoc (List.remove_assoc name (W.members_of settle.payload))

(* [settled_with] for a job an engine with a model did, which says that it was
   done with that. *)
let settled ?engine ?outcome served job =
  settled_with
    (fun what said -> Check.equal what (snd (done_with ?engine job)) said)
    ?outcome served job

(* How many programs [instrument] names, each by its name and its version and
   by nothing else. *)
let programs_of instrument =
  let things = Yojson.Safe.Util.to_list instrument in
  List.iter
    (fun thing ->
      Check.equal
        (Check.shown thing ^ " is a program, by its name and its version")
        (strs [ "name"; "version" ])
        (strs (List.sort compare (Yojson.Safe.Util.keys thing))))
    things;
  List.length things

(* [settled_with] for a job for a text. It says it is done with the two programs
   the service reads a file with, whichever it came to use, and says the same on
   every message that says it. *)
let settled_text ?outcome served job =
  let first = ref None in
  settled_with
    (fun what said ->
      Check.equal
        (what ^ ": how many programs")
        (`Int 2)
        (`Int (programs_of said));
      match !first with
      | None -> first := Some said
      | Some before -> Check.equal what before said)
    ?outcome served job

(* [job], given back with the units it finished, where it finished any. *)
let released ?(completed = []) job =
  identified job
    (("outcome", str "released")
    ::
    (match completed with
    | [] -> []
    | units -> [ ("completedUnits", strs units) ]))

(* Somebody asks for [job] to be stopped. Wait until the worker has heard of
   it, which its log says. *)
let asked_to_stop (served : W.served) kb (job : W.job) =
  W.ask_to_stop kb job;
  Run.eventually ("the worker to hear of the stop of " ^ job.id) 15.0 (fun () ->
      List.find_opt
        (fun line -> member "jobId" line = str job.id)
        (kb_logged served "cancel-requested"))
  |> ignore

(* A text resource about [text], and a mark job on it, queued for the
   worker's next claim that takes it. *)
let mark_job ?metadata ?(about = text) kb name params =
  let resource_id = "res-ws-" ^ name in
  W.resource kb resource_id about;
  W.queued ?metadata kb "mark"
    (match params with
    | `Assoc members -> `Assoc (("resourceId", str resource_id) :: members)
    | other ->
        failwith ("a job's parameters are an object: " ^ Check.shown other))

(* The case [name] of definitions/tables/worker/prompt_cases.ml as a mark job,
   queued. *)
let case_job ?metadata ?about kb name =
  mark_job ?metadata ?about kb name (params name)

(* A mark job's parameters that name its [motivation] and nothing more. *)
let motivated motivation = `Assoc [ ("motivation", str motivation) ]

(* The jobs of an engine used for highlighting alone. *)
let highlighting_only = [ Dispatcher_world.marks "highlighting" ]

(* A highlighting job of nothing more, queued. *)
let highlighting_job ?metadata ?about kb name =
  mark_job ?metadata ?about kb name (motivated "highlighting")

(* A linking job's parameters, asking for the entity types [types]. *)
let linking types =
  `Assoc [ ("motivation", str "linking"); ("entityTypes", strs types) ]

(* The schema definitions/tables/worker/prompt_cases.ml's tagging cases are
   asked with, as the dispatcher adds it to the job it hands over: two
   categories. *)
let argument () = Check.at (params "tagging-claim") [ "schema" ]

(* That schema with its first category, Claim, alone. *)
let argument_of_claims () =
  match argument () with
  | `Assoc members ->
      `Assoc
        (List.map
           (fun (key, value) ->
             match (key, value) with
             | "tags", `List (claim :: _) -> (key, `List [ claim ])
             | "tags", _ ->
                 failwith
                   "definitions/tables/worker/prompt_cases.ml's tagging schema \
                    has no tags"
             | _ -> (key, value))
           members)
  | other -> failwith ("a tagging schema is an object: " ^ Check.shown other)

(* A tagging job's parameters, asking for [categories] of [schema]. *)
let tagging schema categories =
  `Assoc
    [
      ("motivation", str "tagging");
      ("schemaId", Check.at schema [ "id" ]);
      ("categories", strs categories);
      ("schema", schema);
    ]

(* The resource definitions/tables/worker/prompt_cases.ml's yield cases are
   focused on. *)
let case_source =
  text_of
    (Check.at (params "yield-markdown")
       [ "context"; "focus"; "resource"; "@id" ])

(* The description of a text resource [id] a yield job is focused on. *)
let source_descriptor id =
  `Assoc
    [
      ("@context", str "https://schema.org");
      ("@id", str id);
      ("name", str "Notes on the engine");
      ( "representations",
        `List
          [
            `Assoc
              [
                ("mediaType", str "text/markdown");
                ("storageUri", str (W.storage_uri id));
                ("rel", str "display");
              ];
          ] );
    ]

(* A yield job of [params] on the resource [source], queued, and held to
   the spec's GenerationJobParams first. What it makes is stored where
   [params] says, or under [stored_as] when a case names it. *)
let yield_job ?stored_as kb ~source params =
  let members =
    match params with
    | `Assoc members -> members
    | other ->
        failwith ("a yield job's parameters are an object: " ^ Check.shown other)
  in
  let members =
    match stored_as with
    | None -> members
    | Some name ->
        let storage_uri = str (Printf.sprintf "file://generated/%s.md" name) in
        if List.mem_assoc "storageUri" members then
          List.map
            (fun (k, v) ->
              if k = "storageUri" then (k, storage_uri) else (k, v))
            members
        else members @ [ ("storageUri", storage_uri) ]
  in
  let params = `Assoc (("resourceId", str source) :: members) in
  (match Protocol.against "GenerationJobParams" params with
  | [] -> ()
  | refusals ->
      failwith
        ("the case's yield job is no GenerationJobParams: "
        ^ String.concat "; " refusals));
  W.queued kb "yield" params

(* A yield job focused on the resource [source] of the short text, asking
   for a title only, and stored as [name]; queued. *)
let titled_yield kb ~source name =
  yield_job ~stored_as:name kb ~source
    (`Assoc
       [
         ("yields", str "resource");
         ("title", str "The Analytical Engine");
         ( "context",
           `Assoc
             [
               ( "focus",
                 `Assoc
                   [
                     ("kind", str "resource");
                     ("resource", source_descriptor source);
                     ( "content",
                       `Assoc [ ("main", str text); ("related", `Assoc []) ] );
                   ] );
               ("graph", `Assoc [ ("nodes", `List []); ("edges", `List []) ]);
               ("metadata", `Assoc []);
             ] );
       ])

(* ── What a job asked, made and said ────────────────────────────────── *)

(* Hold what a worker asked the gateway for, in order, to [expected]. *)
let expect_sequence served expected =
  Check.equal "what it asked the gateway for" (strs expected)
    (strs (W.sequence served))

(* A PDF's media type as a record may state it: as it was given. *)
let stated_pdf = "Application/PDF; version=1.7"

(* A look at what the record says of a resource. *)
let look = "emit browse:resource-requested"

(* What a job that found a text there already asked of the gateway, in order,
   with each run of looks as one: how often it looks is not fixed. *)
let expect_looked served expected =
  let rec one_look = function
    | a :: (b :: _ as rest) when a = look && b = look -> one_look rest
    | a :: rest -> a :: one_look rest
    | [] -> []
  in
  Check.equal "what it asked the gateway for, each run of looks as one"
    (strs expected)
    (strs (one_look (W.sequence served)))

(* ── A resource's text, as a job adds it ─────────────────────────────── *)

(* The addition of a file to the resource [id], as [W.sequence] names it. *)
let added_to id = Printf.sprintf "POST /resources/%s/representations" id
let additions (w : W.t) = Dynarray.to_list w.own.world.archivist.additions

(* The one file the worker added to a resource. *)
let addition_of (w : W.t) =
  match additions w with
  | [ addition ] -> addition
  | additions ->
      failwith
        (Printf.sprintf "it added %d files, not one" (List.length additions))

(* The ExtractionOutcome of the anchored text [addition] is. *)
let outcome_of (addition : Archivist_standin.addition) =
  Page_anchored_text.unpacked addition.added_file

(* The bytes of a file the extraction table holds beside its cases, from the
   directory of fixtures it names. The suite runs from the root of the
   repository, which the directory is given from. *)
let held_beside
    (which :
      Xynolog_protocol.Tables.Worker_extraction_cases.held_beside -> string) =
  let ({ fixtures; held_beside; _ }
        : Xynolog_protocol.Tables.Worker_extraction_cases.t) =
    (Protocol.tables ()).worker_extraction_cases
  in
  In_channel.with_open_bin
    (Filename.concat fixtures (which held_beside))
    In_channel.input_all

(* A job for the text of the PDF [id], queued. *)
let text_job ?metadata ?replaces kb id =
  W.queued ?metadata kb "yield"
    (`Assoc
       ([
          ("resourceId", str id);
          ("yields", str "anchored-text");
          ("mediaType", str "application/pdf");
        ]
       @
       match replaces with
       | Some checksum -> [ ("replaces", str checksum) ]
       | None -> []))

(* Hold that [addition] states what a job's text states: the job, the checksum
   of the bytes [read], and the text it is in place of, if any. How many
   programs it says it was read with is returned. *)
let expect_added ?replaces ~read (job : W.job)
    (addition : Archivist_standin.addition) =
  Check.equal "what its text's upload states, but for what read it"
    (`Assoc
       (List.sort compare
          ([
             ("format", str Page_anchored_text.media_type);
             ("rel", str Page_anchored_text.rel);
             ("contentChecksum", str (Archivist_standin.sha256 read));
             ("jobId", str job.id);
             ("attempt", str (string_of_int job.attempt));
           ]
          @
          match replaces with
          | Some checksum -> [ ("replaces", str checksum) ]
          | None -> [])))
    (`Assoc
       (List.sort compare
          (List.filter_map
             (fun (name, value) ->
               if name = "instrument" then None else Some (name, str value))
             addition.added_fields)));
  match List.assoc_opt "instrument" addition.added_fields with
  | Some instrument -> programs_of (Yojson.Safe.from_string instrument)
  | None -> failwith "its text does not say what read it"

(* What a mark job that made nothing asked of the gateway, in order. *)
let made_nothing (job : W.job) =
  [
    "emit job:claim";
    "emit browse:resource-requested";
    "GET /resources/" ^ job.resource_id;
    "emit job:settle";
    "emit job:claim";
  ]

(* What a yield job that made a text and cited nothing asked of the gateway, in
   order. The link from its source is the record's to make. *)
let yielded =
  [ "emit job:claim"; "POST /resources"; "emit job:settle"; "emit job:claim" ]

let all_but_last items =
  List.filteri (fun at _ -> at < List.length items - 1) items

(* Hold that the worker said nothing on any of [channels]. *)
let said_nothing served channels =
  List.iter
    (fun channel ->
      Check.equal ("its " ^ channel) (`List [])
        (`List (W.payloads served channel)))
    channels

(* What the worker committed: each batch's payload, its annotations without
   created. *)
let committed served =
  `List
    (List.map
       (function
         | `Assoc members ->
             `Assoc
               (List.map
                  (fun (k, v) ->
                    if k = "annotations" then (k, without_created v) else (k, v))
                  members)
         | other -> other)
       (W.payloads served "mark:commit"))

(* What the worker committed: each batch's annotations, without created. *)
let batches served =
  `List
    (List.map
       (fun p -> without_created (member "annotations" p))
       (W.payloads served "mark:commit"))

(* How many annotations each batch the worker committed carried. *)
let sizes_of_batches (w : W.t) =
  `List
    (List.map
       (fun (c : W.commit) -> `Int (List.length c.annotations))
       (Dynarray.to_list w.own.commits))

let expect_commits_count (w : W.t) n =
  Check.equal "the batches it committed" (`Int n)
    (`Int (Dynarray.length w.own.commits))

let tag_body category =
  `Assoc
    [
      ("type", str "TextualBody");
      ("value", str category);
      ("purpose", str "tagging");
      ("format", str "text/plain");
      ("language", str "en");
    ]

(* An unresolved reference's body: the entity type, as a tag. *)
let entity kind = `List [ tag_body kind ]

(* A tag's bodies: the category, and the schema it is a category of. *)
let tagged category =
  `List
    [
      tag_body category;
      `Assoc
        [
          ("type", str "TextualBody");
          ("value", Check.at (argument ()) [ "id" ]);
          ("purpose", str "classifying");
          ("format", str "text/plain");
        ];
    ]

(* A comment's body: what the model wrote, as plain text, in the language
   the job asked for. *)
let comment ~language value =
  `List
    [
      `Assoc
        [
          ("type", str "TextualBody");
          ("value", str value);
          ("purpose", str "commenting");
          ("format", str "text/plain");
          ("language", str language);
        ];
    ]

(* Where a unit stands, as a checkpoint says it. *)
let cursor ~next ~size ~found ~emitted ~errors =
  `Assoc
    [
      ("next", `Int next);
      ("size", `Int size);
      ("found", `Int found);
      ("emitted", `Int emitted);
      ("errors", `Int errors);
    ]

(* A checkpoint of [job]: the units it names finished, and where each unit
   of [cursors] stands. *)
let checkpoint ?(completed = []) (job : W.job) cursors =
  `Assoc
    (identity_members job
    @ [ ("completedUnits", strs completed); ("unitCursors", `Assoc cursors) ])

let checkpoints served = `List (W.payloads served "job:checkpoint")

(* ── What a mark job reports ────────────────────────────────────────── *)

(* The report of a mark job that has made [count] so far. *)
let creating job count =
  report job 60 (code ~members:[ ("count", `Int count) ] "creating-annotations")

(* The report of a mark job of [motivation] that finished, having made
   [count]. *)
let complete_created ?extra job motivation count =
  report ?extra job 100
    (code
       ~members:[ ("count", `Int count); ("motivation", str motivation) ]
       "complete-created")

(* The end of [job], done, with [result]. *)
let completed job result =
  identified job [ ("outcome", str "completed"); ("result", `Assoc result) ]

(* An entity type among the finished, with what it found and recorded, and
   what a count said was missed when it said so: the pieces, what they
   found, and what was counted. *)
let finished_type ?under_reported kind ~found ~persisted =
  `Assoc
    ([
       ("value", str kind);
       ("foundCount", `Int found);
       ("persistedCount", `Int persisted);
     ]
    @
    match under_reported with
    | Some (pieces, found, counted) ->
        [
          ( "underReported",
            `Assoc
              [
                ("pieces", `Int pieces);
                ("found", `Int found);
                ("counted", `Int counted);
              ] );
        ]
    | None -> [])

(* A report of where a linking job of [types] stands while it works on the
   entity type [kind]. [expected] is left out until a count has said it. *)
let detecting ~types job kind percentage ~processed ~found ?expected ~emitted
    completed =
  report job percentage
    (code ~members:[ ("entityType", str kind) ] "detecting-entities")
    ~extra:
      ([
         ("current", `Assoc [ ("kind", str "entity-type"); ("value", str kind) ]);
         ("processed", `Int processed);
         ("total", `Int (List.length types));
         ("entitiesFound", `Int found);
       ]
      @ (match expected with
        | Some n -> [ ("entitiesExpected", `Int n) ]
        | None -> [])
      @ [
          ("entitiesEmitted", `Int emitted); ("completedItems", `List completed);
        ])

(* The report of a linking job that finished, having made [count]. *)
let linking_complete job ~count ~expected completed =
  complete_created job "linking" count
    ~extra:
      [
        ("entitiesExpected", `Int expected); ("completedItems", `List completed);
      ]

(* Where a tagging job of two categories stands as it begins [category],
   with [processed] of them behind it. *)
let on_category category processed completed =
  [
    ("current", `Assoc [ ("kind", str "category"); ("value", str category) ]);
    ("processed", `Int processed);
    ("total", `Int 2);
    ("completedItems", `List completed);
  ]

(* A category among a tagging job's finished, with what it found. *)
let found_in category count =
  `Assoc [ ("value", str category); ("foundCount", `Int count) ]

let analyzing_tags ?extra job percentage =
  report ?extra job percentage (code "analyzing-tags")

(* The report of a tagging job that has made [count] so far. *)
let creating_tags job count =
  report job 60
    (code ~members:[ ("count", `Int count) ] "creating-tag-annotations")

(* A failure's payload, its error taken away, and the error. *)
let failure_of payload =
  match payload with
  | `Assoc members ->
      let error =
        match List.assoc_opt "error" members with
        | Some (`String error) -> error
        | _ ->
            failwith ("a failure whose error is no text: " ^ Check.shown payload)
      in
      (`Assoc (List.remove_assoc "error" members), error)
  | other -> failwith ("a failure is an object: " ^ Check.shown other)

(* A failure of [job], without its error. *)
let failed ?failure_class job =
  identified job
    (("outcome", str "failed")
    ::
    (match failure_class with
    | Some c -> [ ("failureClass", str c) ]
    | None -> []))

(* Hold that [said] carries [words]. *)
let says what said words =
  Check.that
    (Printf.sprintf "%s says %S: %s" what words said)
    (Re.execp (Re.compile (Re.str words)) said)

let uploads (w : W.t) = Dynarray.to_list w.own.world.archivist.uploads

(* The one resource the worker uploaded. *)
let upload_of (w : W.t) =
  match uploads w with
  | [ upload ] -> upload
  | uploads ->
      failwith
        (Printf.sprintf "it uploaded %d resources, not one"
           (List.length uploads))

(* An upload's fields but [apart], and each of [apart] read as JSON. *)
let fields_of (upload : Archivist_standin.upload) apart =
  ( `Assoc
      (List.filter_map
         (fun (k, v) -> if List.mem k apart then None else Some (k, str v))
         upload.fields),
    List.map
      (fun name ->
        match List.assoc_opt name upload.fields with
        | Some value -> Yojson.Safe.from_string value
        | None -> failwith ("its upload has no field " ^ name))
      apart )

(* The end of a yield job that made a resource and [cited] citations, having
   dropped [dropped]. What it made is the record's to say. *)
let generated ?(cited = 0) ?(dropped = 0) job ~truncated =
  completed job
    [
      ("truncated", `Bool truncated);
      ("citations", `Int cited);
      ("citationsDropped", `Int dropped);
    ]

(* ── What a worker says ─────────────────────────────────────────────── *)

(* What a service's words call [provider], as
   definitions/tables/inference/provider_keys.ml states it. *)
let called provider =
  (List.assoc provider (Protocol.tables ()).inference_provider_keys.providers)
    .K.called

(* What a worker's log says of a knowledge base it has confirmed, as
   definitions/tables/service_telemetry/messages.ml's [confirmed] states it for
   every service that serves a knowledge base. *)
let confirmed_log () =
  match
    List.find_opt
      (fun (row : S.smelter_messages_logged_item) -> row.name = "confirmed")
      (Protocol.tables ()).service_telemetry_messages.logged
  with
  | Some row -> row.message
  | None ->
      failwith
        "definitions/tables/service_telemetry/messages.ml states no logged \
         message confirmed"

(* The lines its log wrote as the [logged] row [name] states: at its level,
   each of its fields as [filled] fills it, and each fact it carries there. *)
let expect_logged served name filled =
  let row =
    List.find
      (fun (r : M.smelter_messages_logged_item) -> r.name = name)
      (messages ()).logged
  in
  let shown = function
    | `String s -> s
    | other -> Yojson.Safe.to_string other
  in
  let fields = List.map fst row.fields in
  let lines = kb_logged served name in
  Check.equal
    (Printf.sprintf "what its log says of %s" name)
    (`List
       (List.map
          (fun fill ->
            `Assoc (List.map (fun f -> (f, str (List.assoc f fill))) fields))
          filled))
    (`List
       (List.map
          (fun line ->
            `Assoc (List.map (fun f -> (f, str (shown (member f line)))) fields))
          lines));
  List.iter
    (fun line ->
      Check.equal "the line's level" (str "warn") (member "level" line);
      List.iter
        (fun carried ->
          Check.that
            (Printf.sprintf "the line says %s" carried)
            (match member carried line with `String s -> s <> "" | _ -> false))
        row.carries)
    lines;
  lines

(* The lines the worker's log wrote of a knowledge base it confirmed. *)
let confirmed_logged (served : W.served) =
  logged (Worker_service.stdout served.worker) (confirmed_log ())

(* Hold a line its log wrote of a knowledge base: at [level], of [domain],
   with each of [said] a text. *)
let logs_of ~level ~domain ~said line =
  Check.like "the line its log wrote"
    (`Assoc [ ("level", str level); ("domain", str domain) ])
    line;
  List.iter
    (fun name ->
      Check.that
        (Printf.sprintf "the line says %s" name)
        (match Protocol.at line [ name ] with
        | Some (`String _) -> true
        | _ -> false))
    said

(* Hold that its log says once that a knowledge base refused it, and of
   [kb], with its reason. *)
let logs_refusal served (kb : W.kb) =
  match kb_logged served "refused" with
  | [ line ] ->
      logs_of ~level:"error" ~domain:(W.domain kb) ~said:[ "reason" ] line
  | lines ->
      failwith
        (Printf.sprintf "its log says %d times that a knowledge base refused it"
           (List.length lines))

(* What definitions/tables/worker/messages.ml states a worker calls a mark job
   of [motivation] in what it says. *)
let mark_named motivation =
  Protocol.fill_template (messages ()).job.mark [ ("motivation", motivation) ]

(* What it states a worker calls a job that yields [yields]. *)
let yield_named yields =
  Protocol.fill_template (messages ()).job.yield [ ("yields", yields) ]

(* The detail definitions/tables/worker/messages.ml states for [name], filled.
   *)
let detail name fill =
  match
    List.find_opt
      (fun (row : M.details_item) -> row.name = name)
      (messages ()).details
  with
  | Some row -> Protocol.fill_template row.detail fill
  | None ->
      failwith ("definitions/tables/worker/messages.ml states no detail " ^ name)

(* What definitions/tables/worker/messages.ml states a worker says of a wait,
   for [name], filled. *)
let wait name fill =
  match
    List.find_opt
      (fun (row : M.waits_item) -> row.name = name)
      (messages ()).waits
  with
  | Some row -> Protocol.fill_template row.said fill
  | None ->
      failwith ("definitions/tables/worker/messages.ml states no wait " ^ name)

(* What definitions/tables/worker/messages.ml states a refusal's own words
   are, for [name], filled. *)
let said name fill =
  match
    List.find_opt
      (fun (row : M.said_item) -> row.name = name)
      (messages ()).said
  with
  | Some row -> Protocol.fill_template row.said fill
  | None ->
      failwith
        ("definitions/tables/worker/messages.ml states no refusal's words "
       ^ name)

(* What definitions/tables/worker/messages.ml states a worker says of why an
   answer was withheld, for [name], filled. *)
let stop_detail name fill =
  match
    List.find_opt
      (fun (row : M.stop_details_item) -> row.name = name)
      (messages ()).stop_details
  with
  | Some row -> Protocol.fill_template row.said fill
  | None ->
      failwith
        ("definitions/tables/worker/messages.ml states no stop detail " ^ name)

(* The error definitions/tables/worker/messages.ml states for [name], filled. *)
let error name fill =
  match
    List.find_opt
      (fun (row : M.errors_item) -> row.name = name)
      (messages ()).errors
  with
  | Some row -> Protocol.fill_template row.error fill
  | None ->
      failwith ("definitions/tables/worker/messages.ml states no error " ^ name)

(* ── Who it is, and who said what ────────────────────────────────────── *)

(* The grants [kb]'s issuer has answered the worker's account there. *)
let grants (kb : W.kb) = Issuer.granted kb.world.issuer.grants kb.client

(* Who the gateway named the party that did a thing, or null for none. *)
let by_of = function Some did -> str did | None -> `Null

(* What the worker said on a channel: who the gateway named it, what it
   said, to which scope, and what the gateway answered. *)
let said_on (e : W.emitted) =
  `Assoc
    [
      ("by", by_of e.emitted_by);
      ("payload", e.payload);
      ("scope", match e.scope with Some s -> str s | None -> `Null);
      ("status", match e.status with Some s -> `Int s | None -> `Null);
    ]

(* The answer to the worker's question [asked] of which knowledge base this
   is, as its stream carried it. *)
let answer_to served (asked : W.emitted) =
  let correlation_id =
    match asked.correlation_id with
    | Some id -> str id
    | None -> failwith "it asked which knowledge base this is uncorrelated"
  in
  match
    List.find_opt
      (fun (c : W.carried) -> member "correlationId" c.frame = correlation_id)
      (W.carried served "browse:kb-result")
  with
  | Some answer -> answer
  | None -> failwith "its question was answered on no stream it read"

(* ── Stopping ───────────────────────────────────────────────────────── *)

let exit_code code =
  match code with Some code -> `Int code | None -> `String "a signal"

(* Stop the worker with SIGTERM, and its exit code. *)
let stopped (served : W.served) = exit_code (Worker_service.stop served.worker)

(* Stop the worker while it holds [job], and hold what it does: it exits 0,
   having said that it takes no more jobs and given back this one, with
   [completed], the units it finished. *)
let stopped_holding ?completed served (job : W.job) =
  Check.equal "its exit code" (`Int 0) (stopped served);
  let registrations = W.emits ~channel:"job:register-workers" served in
  let last = List.nth registrations (List.length registrations - 1) in
  Check.equal "the workers it lists as ones that take a job" (`List [])
    (`List
       (List.filter
          (fun worker -> member "id" worker <> `Null)
          (Check.list last.payload [ "workers" ])));
  match W.emits ~channel:"job:settle" served with
  | [ settle ] ->
      Check.equal "the gateway's answer to its end" (`Int 202)
        (match settle.status with Some s -> `Int s | None -> `Null);
      Check.that "it said first that it takes no more"
        (last.arrived < settle.arrived);
      (* Nor is it said what the job was done with: the end is of the worker
         that stops, not of the job's work. *)
      Check.equal "its end" (released ?completed job) settle.payload
  | settles ->
      failwith
        (Printf.sprintf "it ended %d attempts, not one" (List.length settles))

(* ── What a worker exports ──────────────────────────────────────────── *)

(* Where a worker exports, and how soon it does. *)
let exporting (otlp : Otlp.t) =
  [
    ("OTEL_EXPORTER_OTLP_ENDPOINT", Some otlp.endpoint);
    ("OTEL_METRIC_EXPORT_INTERVAL", Some "500");
    ("OTEL_BSP_SCHEDULE_DELAY", Some "100");
  ]

let otlp_json = function
  | Otlp.Text s -> str s
  | Flag b -> `Bool b
  | Number n -> `Float n
  | Unreadable -> str "(unreadable)"

(* Every value [metric] carried under [key], if it carried [key]. *)
let carried_under (metric : Otlp.metric) key =
  Option.map
    (fun (_, values) -> Dynarray.to_list values)
    (Dynarray.find_opt (fun (k, _) -> k = key) metric.attributes)

(* Every value [metric] carried under [key], which it must have carried. *)
let values_of metric key =
  match carried_under metric key with
  | Some values -> values
  | None -> failwith ("the metric carried no " ^ key)

(* The span a worker exported under [name] for [job]. *)
let span_of (otlp : Otlp.t) name (job : W.job) =
  Run.eventually ("the span of " ^ job.id) 15.0 (fun () ->
      Dynarray.find_opt
        (fun (s : Otlp.span) ->
          s.name = name
          && List.assoc_opt "job.id" s.attributes = Some (Text job.id))
        otlp.spans)
