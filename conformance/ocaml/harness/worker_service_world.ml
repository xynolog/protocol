(* A Worker service's world: the service as a process, and everything it
   meets. That is each knowledge base it serves, as the suite stands in for
   one: the trusted issuer, which holds the public half of the worker's key
   on a client of its own; a real gateway, with the harness's stand-in
   Archivist behind it for bytes, for uploads and for the anchored text a
   case gives a PDF; and the suite itself on the gateway's bus, playing the
   two parties a worker asks things of there. As the dispatcher it is told who
   works there, and answers a claim from the jobs a case queued, the end of an
   attempt, and what it has. As the record it answers browse:kb-requested,
   browse:resource-requested, mark:commit and browse:annotation-requested.
   Beside them are a stand-in Ollama and a
   stand-in Anthropic, the providers every knowledge base's engines share.

   A case's worker serves the world's own knowledge base, and, in a case
   about a worker of several, the world's second beside it. The worker is
   pointed at a recording proxy in front of each gateway, so everything it
   sends a knowledge base is read as a transcript: its sign-in, the stream it
   opens, each emit, each read of bytes. Nothing reaches inside the
   process. *)

let member = Yojson.Safe.Util.member
let str s = `String s

(* The payload of the Archivist's refusal [name], one that
   definitions/tables/archivist/messages.ml gives a code and no fill. *)
let refused_by_archivist name =
  let module M = Xynolog_protocol.Tables.Archivist_messages in
  match
    List.find_opt
      (fun (r : M.refusals_item) -> r.name = name)
      (Protocol.tables ()).archivist_messages.refusals
  with
  | Some { message; code = Some code; _ } ->
      `Assoc
        [
          ("message", str (Protocol.fill_template message []));
          ("code", str (M.command_error_code_value code));
        ]
  | Some { code = None; _ } | None ->
      failwith
        ("definitions/tables/archivist/messages.ml states no refusal " ^ name
       ^ " with a code")

(* The payload of the dispatcher's refusal [name], one that
   definitions/tables/dispatcher/messages.ml gives no fill. *)
let refused_by_dispatcher name =
  let refusal = Dispatcher_world.refusal name in
  `Assoc
    [
      ("message", str (Dispatcher_world.refusal_text name));
      ( "code",
        match refusal.code with
        | Some code -> str (Dispatcher_world.code_word code)
        | None -> failwith ("the dispatcher's refusal " ^ name ^ " has no code")
      );
    ]

(* The client the world's own knowledge base's issuer holds the worker's key
   on: the worker's account there; and what that issuer calls it. *)
let worker_client = "xynolog-worker"
let worker_called = "The Upstairs Worker"

(* The worker's account at the second knowledge base's issuer, and what that
   one calls it: others than the first's, so that who the worker is at each is
   told apart. *)
let second_worker_client = "xynolog-worker-second"
let second_worker_called = "The Upstairs Worker, visiting"

(* The case of definitions/tables/kb_identity/cases.ml the second knowledge
   base is. *)
let second_kb = "plain scalars, and a version, which names nothing"

(* The variable an Anthropic engine's entry names for its key (apiKeyEnv).
   It is not one the provider's own library reads, so a worker that reaches
   the stand-in read the variable its document names. *)
let anthropic_key_variable = "WORKER_SERVICE_ANTHROPIC_KEY"

(* What the stand-in Anthropic says of a model unless a case says
   otherwise: it reads far more than it writes, and answers in a schema. *)
let anthropic_model : Anthropic.facts =
  {
    max_input_tokens = 200_000;
    max_output_tokens = 64_000;
    structured_outputs = true;
  }

(* An engine a case's worker runs: a provider and a model. An engine is no
   principal: the gateway names a worker by its account, and what a worker
   says of an engine is what it did a job with, never who did it. *)
type engine = { provider : string; model : string }

(* The engines the suite's workers run, two of each provider, so that a case
   can start a worker of two. *)
let ollama_engines =
  [
    { provider = "ollama"; model = "gemma2:27b" };
    { provider = "ollama"; model = "library/llama3" };
  ]

let anthropic_engines =
  [
    { provider = "anthropic"; model = "claude-sonnet-5" };
    { provider = "anthropic"; model = "claude-3.5-sonnet" };
  ]

(* ── Jobs ───────────────────────────────────────────────────────────── *)

(* A job a case queued, and what a case reads of it. *)
type job = {
  id : string;
  job_type : string;
  resource_id : string;
  attempt : int;  (** The attempt it is claimed in. *)
  context : Yojson.Safe.t option;
      (** What its resource is to be made from, which its holder is given beside
          the job. *)
  running : Yojson.Safe.t;
      (** The JobRunning, as whoever claims it is given it, but for which of
          their workers that is. *)
}

(* Whether a worker's filter takes [job]: its type, and each parameter the
   filter states. *)
let takes filter job =
  member "jobType" filter = str job.job_type
  &&
  match member "params" filter with
  | `Assoc stated ->
      List.for_all
        (fun (name, value) -> member name (member "params" job.running) = value)
        stated
  | _ -> false

(* ── What a knowledge base was asked ─────────────────────────────────── *)

(* A batch a worker committed, as the record received it. *)
type commit = {
  committed_to : string;  (** The resource. *)
  committed_job : Yojson.Safe.t;
  committed_attempt : Yojson.Safe.t;
  annotations : Yojson.Safe.t list;
  committed_with : Yojson.Safe.t;  (** The instrument the worker states. *)
  committed_by : Yojson.Safe.t;  (** The DID the gateway stamped it with. *)
}

(* One job:claim the dispatcher received: who claimed, for which of their
   workers, and the job it was answered with. *)
type claim = {
  claimed_by : Yojson.Safe.t;
  worker : string;
  mutable answered : string option;
}

(* A job that a worker of the service holds: the one of the queue, which
   worker, and in which attempt. *)
type holding = { held : job; by_worker : string }

(* How a knowledge base answers a worker that asks which it is, when a case
   says otherwise than its plain answer: with another domain, with
   browse:kb-failed, or not at all. *)
type confirmation = Domain of string | Kb_failed of string | Unanswered

(* What a case has the suite's parties do instead of their plain answer.
   [claim] answers a claim with a refusal: its code, when it has one, and
   its message. [hand_any_job] answers a claim with the next job whatever the
   worker takes: what no dispatcher does. [listed] runs when the queue is asked
   for its jobs, before it answers. [commit] runs when a batch
   arrives and before it is acknowledged, and may refuse it with a reason.
   [described] runs when a resource's description is asked for and before it
   is answered. [confirm] runs when the worker asks which knowledge base this
   is and before it is answered, and may answer otherwise than this
   knowledge base's domain. Each runs in a fiber of its own, and may wait. *)
type hooks = {
  claim : (unit -> (string option * string) option) option;
  hand_any_job : bool;
  listed : (unit -> unit) option;
  commit : (commit -> string option) option;
  described : (string -> unit) option;
  confirm : (unit -> confirmation option) option;
}

let no_hooks =
  {
    claim = None;
    hand_any_job = false;
    listed = None;
    commit = None;
    described = None;
    confirm = None;
  }

(* A knowledge base a worker serves, as the suite stands in for it: its
   world, behind the issuer that holds the worker's key on [client], and the
   suite on its bus as the dispatcher and the record. *)
type kb = {
  world : World.t;
  client : string;  (** The worker's account here. *)
  called : string;  (** What the issuer calls that account. *)
  queue : job Dynarray.t;
      (** Jobs waiting to be claimed, in order. A claim is answered with the
          first that its worker takes. *)
  registrations : Yojson.Safe.t Dynarray.t;
      (** Each job:register-workers, in order. Who works here is what the last
          one says. *)
  claims : claim Dynarray.t;
  holdings : (string, holding) Hashtbl.t;  (** By the job's id. *)
  standing : (string, Yojson.Safe.t) Hashtbl.t;
      (** Every job the queue has, as it stands: a Job, by its id. *)
  profiles : Yojson.Safe.t Dynarray.t;
      (** What the record was told principals are called: each
          principal:profile, in order. *)
  descriptors : (string, Yojson.Safe.t) Hashtbl.t;
      (** What the record answers browse:resource-requested with. *)
  descriptor_reads : string Dynarray.t;
  commits : commit Dynarray.t;  (** Acknowledged or not. *)
  recorded : (string, Yojson.Safe.t list) Hashtbl.t;
      (** What the record holds, per resource: an annotation is recorded once,
          by its id. *)
  violations : string Dynarray.t;
      (** What the suite did wrong, as a party a worker meets. *)
  mutable hooks : hooks;
  mutable peer : World.responder option;
}

(* The channels the suite hears on a knowledge base's bus, as its dispatcher
   and its record. *)
let heard_channels =
  [
    "principal:profile";
    "job:register-workers";
    "job:claim";
    "job:settle";
    "job:status-requested";
    "job:list-requested";
    "browse:kb-requested";
    "browse:resource-requested";
    "mark:commit";
    "browse:annotation-requested";
  ]

let domain kb = kb.world.kb.domain

(* The DID the gateway names the worker by here: its account's. *)
let did kb = Protocol.agent_did (domain kb) (Issuer.subject_of kb.client)

(* What the record has been told the worker is called here, each name once,
   once it has been told of any. *)
let names_told kb =
  Run.eventually
    ("the record of " ^ domain kb ^ " to be told what the worker is called")
    15.0
    (fun () ->
      match
        List.filter_map
          (fun profile ->
            if member "_userId" profile = str (did kb) then
              Some (member "name" profile)
            else None)
          (Dynarray.to_list kb.profiles)
      with
      | [] -> None
      | names -> Some (`List (List.sort_uniq compare names)))

(* The temperature of a generation whose job states none: what every case of
   definitions/tables/worker/prompt_cases.ml with such a job asks an Ollama
   for. *)
let default_temperature () =
  let open Xynolog_protocol.Tables.Worker_prompt_cases in
  let asked =
    List.concat_map
      (function
        | Yield { params; requests; _ } when member "temperature" params = `Null
          ->
            List.filter_map
              (function
                | Ollama { options; _ } -> Some options.temperature
                | Anthropic _ -> None)
              requests
        | _ -> [])
      (Protocol.tables ()).worker_prompt_cases.cases
  in
  match List.sort_uniq compare asked with
  | [ temperature ] -> temperature
  | _ ->
      failwith
        "definitions/tables/worker/prompt_cases.ml states no one temperature \
         for a generation whose job states none"

(* What [job] is done with on [engine], as the worker states it
   (WORKER-SERVICE.md G6): the engine's model, by its provider, at the
   temperature it is asked at, which Anthropic is asked none, and, for a job
   that makes a resource, at its length. *)
let instrument ?(engine = List.hd ollama_engines) job =
  let stated name otherwise =
    match member name (member "params" job.running) with
    | `Null -> otherwise
    | value -> value
  in
  let detects = job.job_type = "mark" in
  let settings =
    (if engine.provider = "anthropic" then []
     else
       [
         ( "temperature",
           if detects then `Int 0
           else stated "temperature" (`Float (default_temperature ())) );
       ])
    @
    if detects then []
    else
      [
        ( "maxTokens",
          stated "maxTokens"
            (`Int (Protocol.client_timing "generationTokensCount")) );
      ]
  in
  `List
    [
      `Assoc
        ([ ("name", str engine.model); ("provider", str engine.provider) ]
        @ if settings = [] then [] else [ ("settings", `Assoc settings) ]);
    ]

(* What a worker's document says of this knowledge base: its domain, its
   gateway at [gateway_url], its issuer and the client the worker signs in
   as there, and the engines the worker offers it. *)
let configuration ?client kb gateway_url engines =
  `Assoc
    [
      ("domain", str (domain kb));
      ("gatewayUrl", str gateway_url);
      ( "identity",
        `Assoc
          [
            ("issuer", str kb.world.issuer.origin);
            ("clientId", str (Option.value client ~default:kb.client));
          ] );
      ("engines", `List engines);
    ]

let storage_uri id = "file://worker-service/" ^ id

(* A resource's description on the bus, with no bytes behind the
   gateway. *)
let describe ?(name = "A resource") ?checksum ?language kb id media_type =
  Hashtbl.replace kb.descriptors id
    (`Assoc
       [
         ("@context", str "https://schema.org");
         ("@id", str id);
         ("name", str name);
         ( "representations",
           `List
             [
               `Assoc
                 ([
                    ("mediaType", str media_type);
                    ("storageUri", str (storage_uri id));
                    ("rel", str "display");
                  ]
                 @ (match checksum with
                   | Some checksum -> [ ("checksum", str checksum) ]
                   | None -> [])
                 @
                 match language with
                 | Some language -> [ ("language", str language) ]
                 | None -> []);
             ] );
       ])

(* A text resource: its bytes behind the gateway, and its description on
   the bus. *)
let resource ?(media_type = "text/markdown") ?name kb id text =
  let archivist = kb.world.archivist in
  Hashtbl.replace archivist.resources id
    (Archivist_standin.display (storage_uri id) media_type);
  Hashtbl.replace archivist.content (storage_uri id) text;
  describe ?name ~checksum:(Archivist_standin.sha256 text) kb id media_type

(* ── A resource's anchored text ──────────────────────────────────────── *)

(* A PDF, by its description and its bytes behind the gateway, and with no
   anchored text. The bytes are no PDF's unless a case gives them. A resource
   that is there is given them as its new content, and its log has both.
   [media_type] is how the record states what it is, and [language] the
   language it states, if any. *)
let pdf ?(media_type = "application/pdf") ?language ?bytes kb id =
  let bytes = Option.value bytes ~default:("%PDF- of " ^ id) in
  let archivist = kb.world.archivist in
  let log = Option.value ~default:[] (Hashtbl.find_opt archivist.events id) in
  let given =
    if Hashtbl.mem archivist.resources id then "yield:updated"
    else "yield:created"
  in
  Hashtbl.replace archivist.events id
    (log
    @ [
        Archivist_standin.stored_event given id
          (List.length log + 1)
          ~payload:[ ("contentChecksum", str (Archivist_standin.sha256 bytes)) ];
      ]);
  Hashtbl.replace archivist.resources id
    (Archivist_standin.display (storage_uri id) media_type);
  Hashtbl.replace archivist.content (storage_uri id) bytes;
  describe ~checksum:(Archivist_standin.sha256 bytes) ?language kb id media_type

(* The description of the PDF a job made, once it is made, which the record
   answers with from then on. *)
let describe_made kb (upload : Archivist_standin.upload) =
  describe
    ~checksum:(Archivist_standin.sha256 upload.file)
    kb upload.resource_id "application/pdf"

let anchored_text_bytes = Yojson.Safe.to_string

(* The resource [id] has [text] as its anchored text from now on, in place of
   any it had: read from its display's bytes, or from the bytes of
   [read_from]. *)
let give_text ?read_from kb id text =
  let bytes = anchored_text_bytes text in
  let description = Hashtbl.find kb.descriptors id in
  let representations =
    List.filter
      (fun r -> member "rel" r <> str Page_anchored_text.rel)
      (Check.list description [ "representations" ])
  in
  let read_from =
    match (read_from, representations) with
    | Some checksum, _ -> checksum
    | None, display :: _ ->
        Yojson.Safe.Util.to_string (member "checksum" display)
    | None, [] -> failwith (id ^ " has no display")
  in
  let stored = Archivist_standin.anchored_text id read_from in
  Archivist_standin.hold_beside kb.world.archivist id stored bytes;
  let representation = Archivist_standin.representation stored bytes in
  Hashtbl.replace kb.descriptors id
    (match description with
    | `Assoc members ->
        `Assoc
          (List.map
             (function
               | "representations", _ ->
                   ( "representations",
                     `List (representations @ [ representation ]) )
               | other -> other)
             members)
    | other -> failwith ("a description is an object: " ^ Check.shown other));
  representation

(* What a read says in its `Accept` it wants: one that names no file by its
   checksum, for which an `Accept` says nothing. *)
let wanted (r : Client_proxy.request) =
  match Http.Header.get r.headers "accept" with
  | Some accept
    when r.meth = "GET" && (not (String.contains r.path '?')) && accept <> "*/*"
    ->
      Some accept
  | _ -> None

(* A worker's read of the anchored text of the resource [id], as [sequence]
   names it. *)
let text_read id =
  Printf.sprintf "GET /resources/%s for %s" id Page_anchored_text.media_type

(* ── The queue ───────────────────────────────────────────────────────── *)

let members_of = function
  | `Assoc members -> members
  | other -> failwith ("not an object: " ^ Check.shown other)

(* [json] with [members] in place of those of their names. *)
let with_members members json =
  `Assoc
    (List.filter
       (fun (name, _) -> not (List.mem_assoc name members))
       (members_of json)
    @ members)

let only names json =
  List.filter (fun (name, _) -> List.mem name names) (members_of json)

let instant = "2026-01-01T00:00:01.000Z"

(* The queue has [job] as it stands from now on: a Job, one write after it was
   last written. *)
let stands kb id job =
  let revision =
    match Hashtbl.find_opt kb.standing id with
    | Some before -> (
        match Protocol.at before [ "metadata"; "revision" ] with
        | Some (`Int n) -> n + 1
        | _ -> failwith (id ^ " has no revision"))
    | None -> 1
  in
  let metadata =
    with_members [ ("revision", `Int revision) ] (member "metadata" job)
  in
  let job = with_members [ ("metadata", metadata) ] job in
  (match Protocol.against "Job" job with
  | [] -> ()
  | refusals ->
      failwith
        ("the suite's queue would have what is no Job: "
        ^ String.concat "; " refusals));
  Hashtbl.replace kb.standing id job;
  job

(* A job of [params], as whoever asks for it states them and with what the
   dispatcher adds, queued for the next claim that takes it. [metadata] are
   members a case sets over the plain ones: one with a [retryCount] is claimed
   in the attempt after so many. *)
let queued ?(metadata = []) kb job_type params =
  let id = Fresh.job_id () in
  let metadata =
    with_members metadata
      (`Assoc
         [
           ("id", str id);
           ("type", str job_type);
           ("userId", str (World.person_did kb.world "requester"));
           ("created", str "2026-01-01T00:00:00.000Z");
           ("retryCount", `Int 0);
           ("maxRetries", `Int 3);
         ])
  in
  let context = List.assoc_opt "context" (members_of params) in
  let annotation =
    Option.bind context (fun context ->
        Protocol.at context [ "focus"; "annotation"; "id" ])
  in
  let params =
    `Assoc
      (List.remove_assoc "context" (members_of params)
      @ match annotation with Some id -> [ ("annotationId", id) ] | None -> [])
  in
  let attempt = Yojson.Safe.Util.to_int (member "retryCount" metadata) + 1 in
  let waiting =
    stands kb id
      (`Assoc
         [
           ("status", str "pending"); ("metadata", metadata); ("params", params);
         ])
  in
  let job =
    {
      id;
      job_type;
      resource_id = Yojson.Safe.Util.to_string (member "resourceId" params);
      attempt;
      context;
      running =
        with_members
          [
            ("status", str "running");
            ("attempt", `Int attempt);
            ("holder", str (did kb));
            ("startedAt", str instant);
            ("heardAt", str instant);
            ("progress", `Assoc []);
          ]
          waiting;
    }
  in
  Dynarray.add_last kb.queue job;
  job

(* The queue has a job of somebody else's, [job], a Job that no claim is
   given. *)
let has_beside kb job =
  let id = Yojson.Safe.Util.to_string (Check.at job [ "metadata"; "id" ]) in
  ignore (stands kb id job : Yojson.Safe.t)

(* What [worker] takes by the last word of who works here, if it is of that. *)
let accepts kb worker =
  match Dynarray.find_last kb.registrations with
  | None -> None
  | Some registration ->
      List.find_map
        (fun listed ->
          if member "id" listed = str worker then
            Some (Check.list listed [ "accepts" ])
          else None)
        (Check.list registration [ "workers" ])

(* [worker] is given [job]: the reply to its claim. *)
let hand_over kb worker job =
  Hashtbl.replace kb.holdings job.id { held = job; by_worker = worker };
  let running =
    stands kb job.id (with_members [ ("worker", str worker) ] job.running)
  in
  `Assoc
    (("job", running)
    ::
    (match job.context with
    | Some context -> [ ("context", context) ]
    | None -> []))

(* How [job], which is held, stands once its holder has said [payload]. One
   that is to be tried again waits by what the queue says of it, and is given to
   no claim: a case that wants its next attempt queues that. *)
let ended kb (job : job) payload =
  let running = Hashtbl.find kb.standing job.id in
  let stated names = only names running in
  let described = stated [ "params" ] in
  let attempted =
    stated [ "attempt"; "holder"; "startedAt"; "progress"; "cancelRequested" ]
  in
  let failure = only [ "error"; "failureClass" ] payload in
  let over = ("completedAt", str instant) in
  let as_ status ?(metadata = []) members =
    `Assoc
      ([
         ("status", str status);
         ("metadata", with_members metadata (member "metadata" running));
       ]
      @ described @ members)
  in
  let waits_again ?metadata () =
    as_ "pending" ?metadata
      [
        ( "lastAttempt",
          `Assoc
            (stated [ "attempt"; "holder" ]
            @ (("endedAt", str instant) :: failure)) );
      ]
  in
  let asked_to_stop = List.mem_assoc "cancelRequested" attempted in
  let number name =
    Yojson.Safe.Util.to_int (Check.at running [ "metadata"; name ])
  in
  let retries = number "retryCount" in
  match member "outcome" payload with
  | `String "completed" ->
      as_ "complete" (attempted @ (over :: only [ "result" ] payload))
  | `String "released" when asked_to_stop ->
      as_ "cancelled" (attempted @ [ over ])
  | `String "released" -> waits_again ()
  | `String "failed"
    when retries < number "maxRetries"
         && (not asked_to_stop)
         && not
              (List.mem
                 (member "failureClass" payload)
                 [ str "deterministic"; str "withheld" ]) ->
      waits_again ~metadata:[ ("retryCount", `Int (retries + 1)) ] ()
  | `String "failed" -> as_ "failed" (attempted @ (over :: failure))
  | other -> failwith (Check.shown other ^ " is no end of an attempt")

let peer kb =
  match kb.peer with
  | Some peer -> peer
  | None -> failwith "the suite is not on this knowledge base's bus"

(* Emit as a party on the bus: the dispatcher's announcements, and the record's
   word of a resource, on its [scope]. *)
let emit ?correlation_id ?scope kb channel payload =
  let peer = peer kb in
  match
    World.emit kb.world peer.token
      (`Assoc
         ([ ("channel", str channel); ("payload", payload) ]
         @ (match scope with
           | Some scope -> [ ("scope", str scope) ]
           | None -> [])
         @
         match correlation_id with
         | Some c ->
             [ ("correlationId", str c); ("clientId", str peer.client_id) ]
         | None -> []))
  with
  | { status = 202; _ } -> ()
  | reply ->
      failwith
        (Printf.sprintf "the gateway refused the suite's %s: %d %s" channel
           reply.status reply.text)

(* Tell everyone how [job] stands, as the dispatcher does. *)
let announce kb job =
  emit kb "job:announce"
    (`Assoc [ ("jobId", str job.id); ("job", Hashtbl.find kb.standing job.id) ])

(* Somebody asks for [job], which is held, to be stopped: it says so from then
   on, and everyone is told. *)
let ask_to_stop kb job =
  let by = World.person_did kb.world "asks-for-the-stop" in
  ignore
    (stands kb job.id
       (with_members
          [
            ("cancelRequested", `Assoc [ ("by", str by); ("at", str instant) ]);
          ]
          (Hashtbl.find kb.standing job.id))
      : Yojson.Safe.t);
  announce kb job

type listener = { stream : Bus_stream.t; client_id : string; token : string }

(* A stream of the suite's own, naming [channels]: for the replies and
   broadcasts a case reads. *)
let listen kb channels =
  let peer = peer kb in
  let client_id = "listener-" ^ Fresh.hex 8 in
  let stream =
    World.subscribe kb.world peer.token
      (Bus_stream.subscribe_body ~client_id ~global:channels ())
  in
  { stream; client_id; token = peer.token }

(* ── The parties the suite plays ─────────────────────────────────────── *)

let answer kb (frame : Bus_stream.frame) =
  let payload = frame.payload in
  let resource_id =
    match member "resourceId" payload with
    | `String id -> id
    | other -> Check.shown other
  in
  let response value = `Assoc [ ("response", value) ] in
  let failed ?code message =
    `Assoc
      ((match code with Some c -> [ ("code", str c) ] | None -> [])
      @ [ ("message", str message) ])
  in
  match frame.channel with
  | "principal:profile" ->
      Dynarray.add_last kb.profiles payload;
      None
  | "job:register-workers" ->
      Dynarray.add_last kb.registrations payload;
      let held =
        Hashtbl.fold
          (fun id { held; by_worker } all ->
            `Assoc
              [
                ("jobId", str id);
                ("worker", str by_worker);
                ("attempt", `Int held.attempt);
              ]
            :: all)
          kb.holdings []
      in
      Some
        ("job:register-workers-ok", response (`Assoc [ ("held", `List held) ]))
  | "job:claim" -> (
      let worker = Yojson.Safe.Util.to_string (member "worker" payload) in
      let claim =
        { claimed_by = member "_userId" payload; worker; answered = None }
      in
      Dynarray.add_last kb.claims claim;
      let given job =
        claim.answered <- Some job.id;
        Some ("job:claimed", response (hand_over kb worker job))
      in
      let has_one =
        Hashtbl.fold
          (fun _ { held; by_worker } found ->
            if by_worker = worker then Some held else found)
          kb.holdings None
      in
      match
        ( Option.bind kb.hooks.claim (fun refuse -> refuse ()),
          accepts kb worker,
          has_one )
      with
      | Some (code, message), _, _ ->
          Some ("job:claim-failed", failed ?code message)
      | None, None, _ ->
          Some ("job:claim-failed", refused_by_dispatcher "not-registered")
      | None, Some _, Some job -> given job
      | None, Some accepts, None -> (
          let jobs = Dynarray.to_list kb.queue in
          let chosen =
            if kb.hooks.hand_any_job then List.nth_opt jobs 0
            else
              List.find_opt
                (fun job ->
                  List.exists (fun filter -> takes filter job) accepts)
                jobs
          in
          match chosen with
          | None ->
              Some ("job:claim-failed", refused_by_dispatcher "none-pending")
          | Some job ->
              let left = List.filter (fun j -> j != job) jobs in
              Dynarray.clear kb.queue;
              List.iter (Dynarray.add_last kb.queue) left;
              given job))
  | "job:settle" -> (
      let id = Yojson.Safe.Util.to_string (member "jobId" payload) in
      match
        (Hashtbl.find_opt kb.standing id, Hashtbl.find_opt kb.holdings id)
      with
      | None, _ ->
          Some ("job:settle-failed", refused_by_dispatcher "job-not-found")
      | Some _, Some { held; _ }
        when member "attempt" payload = `Int held.attempt ->
          Hashtbl.remove kb.holdings id;
          let job = stands kb id (ended kb held payload) in
          Some
            ( "job:settle-ok",
              response (`Assoc [ ("accepted", `Bool true); ("job", job) ]) )
      | Some job, _ ->
          Some
            ( "job:settle-ok",
              response (`Assoc [ ("accepted", `Bool false); ("job", job) ]) ))
  | "job:status-requested" -> (
      match
        Hashtbl.find_opt kb.standing
          (Yojson.Safe.Util.to_string (member "jobId" payload))
      with
      | Some job -> Some ("job:status-result", response job)
      | None -> Some ("job:status-failed", refused_by_dispatcher "job-not-found")
      )
  | "job:list-requested" ->
      Option.iter (fun happen -> happen ()) kb.hooks.listed;
      let jobs =
        Hashtbl.fold
          (fun _ job all ->
            if
              List.mem
                (Protocol.at payload [ "resourceId" ])
                [ None; Protocol.at job [ "params"; "resourceId" ] ]
            then job :: all
            else all)
          kb.standing []
        |> List.sort (fun a b ->
            let place job =
              ( member "created" (member "metadata" job),
                member "id" (member "metadata" job) )
            in
            compare (place a) (place b))
      in
      Some
        ( "job:list-result",
          response
            (`Assoc
               [
                 ("jobs", `List jobs);
                 ("total", `Int (List.length jobs));
                 ("limit", member "limit" payload);
               ]) )
  | "browse:kb-requested" -> (
      match Option.bind kb.hooks.confirm (fun confirm -> confirm ()) with
      | Some Unanswered -> None
      | Some (Kb_failed message) -> Some ("browse:kb-failed", failed message)
      | confirmation ->
          let domain =
            match confirmation with
            | Some (Domain other) -> other
            | _ -> domain kb
          in
          Some
            ( "browse:kb-result",
              response
                (`Assoc
                   [ ("name", str kb.world.kb.name); ("domain", str domain) ])
            ))
  | "browse:resource-requested" -> (
      Dynarray.add_last kb.descriptor_reads resource_id;
      Option.iter (fun described -> described resource_id) kb.hooks.described;
      match Hashtbl.find_opt kb.descriptors resource_id with
      | None ->
          Some
            ( "browse:resource-failed",
              failed ~code:"not-found" "Resource not found" )
      | Some resource ->
          Some
            ( "browse:resource-result",
              response
                (`Assoc [ ("resource", resource); ("lastSequence", `Int 1) ]) ))
  | "mark:commit" -> (
      let annotations =
        match member "annotations" payload with `List items -> items | _ -> []
      in
      let commit =
        {
          committed_to = resource_id;
          committed_job = member "jobId" payload;
          committed_attempt = member "attempt" payload;
          annotations;
          committed_with = member "instrument" payload;
          committed_by = member "_userId" payload;
        }
      in
      Dynarray.add_last kb.commits commit;
      match Option.bind kb.hooks.commit (fun verdict -> verdict commit) with
      | Some reason -> Some ("mark:commit-failed", failed reason)
      | None ->
          (* The record appends the annotations it does not hold. *)
          let held =
            Option.value ~default:[] (Hashtbl.find_opt kb.recorded resource_id)
          in
          let id a = member "id" a in
          let fresh =
            List.filter
              (fun a -> not (List.exists (fun h -> id h = id a) held))
              annotations
          in
          Hashtbl.replace kb.recorded resource_id (held @ fresh);
          (* persisted is how many of the batch are in the record, appended
             now or held already: never an append tally. *)
          Some
            ( "mark:commit-ok",
              response
                (`Assoc
                   [
                     ("persisted", `Int (List.length annotations));
                     ("annotationIds", `List (List.map id annotations));
                   ]) ))
  | "browse:annotation-requested" -> (
      let wanted = member "annotationId" payload in
      match
        List.find_opt
          (fun a -> member "id" a = wanted)
          (Option.value ~default:[] (Hashtbl.find_opt kb.recorded resource_id))
      with
      | None ->
          Some
            ( "browse:annotation-failed",
              refused_by_archivist "annotation-not-found" )
      | Some annotation ->
          Some
            ( "browse:annotation-result",
              response
                (`Assoc
                   [
                     ("annotation", annotation);
                     ("resource", `Null);
                     ("resolvedResource", `Null);
                   ]) ))
  | channel ->
      Dynarray.add_last kb.violations
        (Printf.sprintf "the suite was sent %s, which it does not answer"
           channel);
      None

(* Stand in for the knowledge base [identity] is, whose issuer holds the
   public half of the worker's key on [client], and calls that account
   [called]. *)
let stand_in ~gateway identity ~client ~called public_key =
  let world =
    World.create ~command:gateway ~kb:identity
      ~accounts:
        [
          ( client,
            { Issuer.proof = Key public_key; roles = []; called = Some called }
          );
        ]
      In_process
  in
  let kb =
    {
      world;
      client;
      called;
      queue = Dynarray.create ();
      registrations = Dynarray.create ();
      claims = Dynarray.create ();
      holdings = Hashtbl.create 4;
      standing = Hashtbl.create 8;
      profiles = Dynarray.create ();
      descriptors = Hashtbl.create 8;
      descriptor_reads = Dynarray.create ();
      commits = Dynarray.create ();
      recorded = Hashtbl.create 8;
      violations = Dynarray.create ();
      hooks = no_hooks;
      peer = None;
    }
  in
  kb.peer <- Some (World.responder world heard_channels (answer kb));
  kb

(* What a failing case shows of this knowledge base: what its record was
   committed and its dispatcher claimed from, and what its gateway
   wrote. *)
let kb_account kb =
  let commit c =
    Yojson.Safe.to_string
      (`Assoc
         [
           ("resourceId", str c.committed_to);
           ("jobId", c.committed_job);
           ("attempt", c.committed_attempt);
           ("annotations", `List c.annotations);
           ("instrument", c.committed_with);
           ("by", c.committed_by);
         ])
  in
  let claim c =
    Yojson.Safe.to_string
      (`Assoc
         [
           ("by", c.claimed_by);
           ("worker", str c.worker);
           ( "answered",
             match c.answered with Some id -> str id | None -> `Null );
         ])
  in
  [ Printf.sprintf "  %s's record was committed:" (domain kb) ]
  @ List.map (fun c -> "    " ^ commit c) (Dynarray.to_list kb.commits)
  @ [ Printf.sprintf "  %s's dispatcher was told who works there:" (domain kb) ]
  @ List.map
      (fun registration -> "    " ^ Yojson.Safe.to_string registration)
      (Dynarray.to_list kb.registrations)
  @ [ Printf.sprintf "  %s's dispatcher was claimed from:" (domain kb) ]
  @ List.map (fun c -> "    " ^ claim c) (Dynarray.to_list kb.claims)
  @ [ Printf.sprintf "  %s's gateway wrote:" (domain kb) ]
  @ List.map
      (fun line -> "    " ^ line)
      (Process.output kb.world.gateway.process)

(* What went wrong here that no case may let pass, and forget what the case
   scripted: a frame outside the spec, an Archivist call or answer outside
   its own, anything the suite itself handed a worker outside the spec, and
   a grant the issuer was told to fail that no grant met. *)
let forget kb =
  let violations = Dynarray.to_list kb.violations @ World.drain kb.world in
  Dynarray.clear kb.violations;
  let issuer = kb.world.issuer in
  let unmet = List.of_seq (Queue.to_seq issuer.failing) in
  Queue.clear issuer.failing;
  Dynarray.clear issuer.met;
  let shown = function
    | Issuer.Unavailable -> "unavailable"
    | Unanswered -> "unanswered"
  in
  let violations =
    violations
    @
    match unmet with
    | [] -> []
    | unmet ->
        [
          Printf.sprintf "%s's issuer was told to fail grants no grant met: %s"
            (domain kb)
            (String.concat ", " (List.map shown unmet));
        ]
  in
  Dynarray.clear kb.queue;
  Dynarray.clear kb.registrations;
  Dynarray.clear kb.claims;
  Hashtbl.reset kb.holdings;
  Hashtbl.reset kb.standing;
  Dynarray.clear kb.profiles;
  Hashtbl.reset kb.descriptors;
  Dynarray.clear kb.descriptor_reads;
  Dynarray.clear kb.commits;
  Hashtbl.reset kb.recorded;
  kb.hooks <- no_hooks;
  let archivist = kb.world.archivist in
  archivist.mode.once_uploaded <- None;
  Dynarray.clear archivist.uploads;
  Dynarray.clear archivist.additions;
  Dynarray.clear archivist.calls;
  Hashtbl.reset archivist.beside;
  archivist.mode.refuse_uploads <- None;
  archivist.mode.refuse_additions <- None;
  violations

(* ── A running worker, as one knowledge base it serves meets it ─────── *)

type served = {
  worker : Worker_service.t;
  proxy : Client_proxy.t;  (** In front of this knowledge base's gateway. *)
  proxies : (kb * Client_proxy.t) list;
      (** In front of the gateway of each knowledge base the worker serves. *)
}

(* The same worker, as [kb] meets it. *)
let at served kb =
  match List.find_opt (fun (k, _) -> k == kb) served.proxies with
  | Some (_, proxy) -> { served with proxy }
  | None -> failwith ("the worker does not serve " ^ domain kb)

let requests served = Dynarray.to_list served.proxy.requests

(* The token a request carried as its bearer. *)
let bearer_of (r : Client_proxy.request) =
  Option.map
    (fun value ->
      if String.starts_with ~prefix:"Bearer " value then
        String.sub value 7 (String.length value - 7)
      else value)
    (Http.Header.get r.headers "authorization")

type sign_in = { signed_in_as : string; token : string }

(* Each sign-in the gateway answered, in order: the DID it answered
   GET /api/users/me with, and the token the worker carried. *)
let sign_ins served =
  List.filter_map
    (fun (r : Client_proxy.request) ->
      match (r.meth, r.path, r.status, r.answer, bearer_of r) with
      | "GET", "/api/users/me", Some 200, Some answer, Some token -> (
          match member "did" answer with
          | `String did -> Some { signed_in_as = did; token }
          | _ -> None)
      | _ -> None)
    (requests served)

(* Every token the worker carried here as its bearer. *)
let tokens served =
  List.sort_uniq compare (List.filter_map bearer_of (requests served))

(* The DID the gateway named the bearer of [r]'s token by, when it signed in
   with it. *)
let by served r =
  match bearer_of r with
  | None -> None
  | Some bearer ->
      Option.map
        (fun s -> s.signed_in_as)
        (List.find_opt (fun s -> s.token = bearer) (sign_ins served))

let is_object = function Some (`Assoc _) -> true | _ -> false

type opened = { opened_by : string option; body : Yojson.Safe.t; closed : bool }

(* Every stream opened: who opened it, what it names, and whether it has
   ended. *)
let streams served =
  List.filter_map
    (fun (r : Client_proxy.request) ->
      match (r.meth, r.path, r.json) with
      | "POST", "/bus/subscribe", Some (`Assoc _ as body) ->
          Some { opened_by = by served r; body; closed = r.closed }
      | _ -> None)
    (requests served)

type carried = { frame : Yojson.Safe.t; carried_at : int }

(* The frames on [channel] the worker's streams carried to it, in the order
   the proxy read them. *)
let carried served channel =
  List.concat_map
    (fun (r : Client_proxy.request) ->
      if r.meth = "POST" && r.path = "/bus/subscribe" then
        List.filter_map
          (fun (event : Client_proxy.event) ->
            match
              if event.event = "bus-event" then Call.parsed event.data else None
            with
            | Some (`Assoc _ as frame) when member "channel" frame = str channel
              ->
                Some { frame; carried_at = event.at }
            | _ -> None)
          (Dynarray.to_list r.events)
      else [])
    (requests served)

(* One POST /bus/emit a worker made. *)
type emitted = {
  channel : string;
  payload : Yojson.Safe.t;
  correlation_id : string option;
  scope : string option;
  emitted_by : string option;
      (** The DID the gateway named the bearer of its token by. *)
  status : int option;  (** What the gateway answered it with. *)
  arrived : int;  (** On the clock the proxy's requests and events share. *)
}

let emit_of served (r : Client_proxy.request) =
  match (r.meth, r.path, r.json) with
  | "POST", "/bus/emit", Some (`Assoc _ as body) -> (
      let text name =
        match member name body with `String s -> Some s | _ -> None
      in
      match (member "channel" body, member "payload" body) with
      | `String channel, (`Assoc _ as payload) ->
          Some
            {
              channel;
              payload;
              correlation_id = text "correlationId";
              scope = text "scope";
              emitted_by = by served r;
              status = r.status;
              arrived = r.arrived;
            }
      | _ -> None)
  | _ -> None

(* Every emit, in the order the gateway received them; of one channel, when
   named. *)
let emits ?channel served =
  List.filter_map
    (fun r ->
      match emit_of served r with
      | Some e when channel = None || channel = Some e.channel -> Some e
      | _ -> None)
    (requests served)

(* The payloads emitted on [channel], in order. *)
let payloads served channel =
  List.map (fun e -> e.payload) (emits ~channel served)

(* The [count]th emit on [channel] that [matches] accepts, once the gateway
   has answered it. *)
let emitted ?(matches = fun _ -> true) ?(count = 1) ?(timeout = 20.0) served
    channel =
  Client_proxy.until ~timeout served.proxy
    (Printf.sprintf "emit %d on %s" count channel) (fun () ->
      List.nth_opt
        (List.filter
           (fun e -> e.status <> None && matches e)
           (emits ~channel served))
        (count - 1))

(* What it asked of this knowledge base's gateway, in the order asked. The
   reports of progress are left out: a worker does not wait for the gateway to
   take one before it goes on, so where they fall among the rest is not fixed.
   Nor is where it says who works there, which it says again once it knows a
   model's limits. Each such list that is answered is a moment its idle workers
   claim at, so claims with nothing between them are given as one. A read that
   says what it wants is given with that ([wanted]). Sign-ins, streams and the
   question of which knowledge base this is are left out too: what a worker does
   as it starts. *)
let sequence served =
  List.filter_map
    (fun (r : Client_proxy.request) ->
      if r.path = "/api/users/me" || r.path = "/bus/subscribe" then None
      else
        match emit_of served r with
        | Some e ->
            if
              List.mem e.channel
                [
                  "browse:kb-requested";
                  "job:register-workers";
                  "job:report-progress";
                ]
            then None
            else Some ("emit " ^ e.channel)
        | None ->
            Some
              (r.meth ^ " " ^ r.path
              ^
              match wanted r with
              | Some accept -> " for " ^ accept
              | None -> ""))
    (requests served)
  |> List.fold_left
       (fun asked next ->
         match asked with
         | last :: _ when last = next && next = "emit job:claim" -> asked
         | _ -> next :: asked)
       []
  |> List.rev

(* Progress reports in a fixed order: by percentage, then by what they
   say. *)
let sorted_progress reports =
  let key p =
    let percentage =
      match Check.at p [ "progress"; "percentage" ] with
      | `Int n -> string_of_int n
      | other -> Yojson.Safe.to_string other
    in
    Printf.sprintf "%6s %s"
      (String.make (max 0 (6 - String.length percentage)) '0' ^ percentage)
      (Yojson.Safe.to_string (Check.canonical p))
  in
  List.sort (fun a b -> compare (key a) (key b)) reports

(* The progress reports of [job_id], in the order of [sorted_progress]. *)
let progress served job_id =
  sorted_progress
    (List.filter
       (fun p -> member "jobId" p = str job_id)
       (payloads served "job:report-progress"))

let clipped json =
  let text = Yojson.Safe.to_string json in
  if String.length text > 300 then String.sub text 0 300 else text

(* Whether [r] was answered that the resource it asked an anchored text of has
   none: a 406, or a 404 whose `code` is `representation`, for a resource with
   no display or none with stored bytes. Either is an answer, and no failure
   (contract/W3C-SELECTORS.md A2). *)
let answered_no_text (r : Client_proxy.request) =
  wanted r = Some Page_anchored_text.media_type
  &&
  match (r.status, r.answer) with
  | Some 406, _ -> true
  | Some 404, Some answer -> member "code" answer = str "representation"
  | _ -> false

(* Every request the gateway refused. That a resource has no anchored text is
   an answer, and no refusal. *)
let refused_requests served =
  List.filter_map
    (fun (r : Client_proxy.request) ->
      match r.status with
      | Some status when status >= 400 && not (answered_no_text r) ->
          Some
            (Printf.sprintf "%s %s answered %d: %s → %s" r.meth r.path status
               (clipped (Option.value r.json ~default:`Null))
               (clipped (Option.value r.answer ~default:`Null)))
      | _ -> None)
    (requests served)

(* What it asked of this knowledge base's gateway, for a failing case. *)
let served_account served =
  List.map
    (fun (r : Client_proxy.request) ->
      let what =
        match emit_of served r with
        | Some e -> "emit " ^ e.channel ^ " " ^ Yojson.Safe.to_string e.payload
        | None when r.path = "/bus/subscribe" ->
            "subscribe "
            ^ Yojson.Safe.to_string (Option.value r.json ~default:`Null)
        | None -> r.meth ^ " " ^ r.path
      in
      Printf.sprintf "    [%s] %s"
        (match r.status with
        | Some status -> string_of_int status
        | None -> "unanswered")
        what)
    (requests served)

(* ── The world ──────────────────────────────────────────────────────── *)

(* A case's world: its own knowledge base, which every case's worker
   serves, the second a case of a worker of two has it serve beside the
   first, the providers both share, and the workers the case started. *)
type t = {
  own : kb;
  gateway : string list;
  command : string list;
  catalogue : string;
  ollama : Ollama.t;
  anthropic : Anthropic.t;
  env : (string * string) list;
      (** The key the worker signs in with at every knowledge base. *)
  public_key : Mirage_crypto_pk.Rsa.pub;
      (** Which each knowledge base's issuer holds on the worker's client there.
      *)
  mutable second : kb option;
  served : served Dynarray.t;
}

(* The Worker service a run starts. *)
let implementation (implementations : Implementations.t) =
  Implementations.only ~suite:"worker-service" "Worker service"
    implementations.workers

let create (implementations : Implementations.t) =
  let command = implementation implementations in
  let catalogue =
    match implementations.model_catalogue with
    | Some file -> file
    | None ->
        failwith
          "a worker's document names a model catalogue, and the \
           implementations file names none (modelCatalogue)"
  in
  (* The worker proves itself with a key: each issuer holds the public half,
     the worker's environment the private. *)
  Lazy.force Fresh.seeded;
  let private_key = Mirage_crypto_pk.Rsa.generate ~bits:2048 () in
  let public_key = Mirage_crypto_pk.Rsa.pub_of_priv private_key in
  let own =
    stand_in ~gateway:implementations.gateway
      (Protocol.kb_identity Protocol.suite_kb)
      ~client:worker_client ~called:worker_called public_key
  in
  let ollama = Ollama.start () in
  let anthropic =
    Anthropic.start
      ~api_key:("sk-ant-conformance-" ^ Fresh.hex 24)
      ~models:(List.map (fun e -> e.model) anthropic_engines)
      ~facts:anthropic_model ()
  in
  {
    own;
    gateway = implementations.gateway;
    command;
    catalogue;
    ollama;
    anthropic;
    env =
      [
        ( "XYNOLOG_OIDC_CLIENT_KEY",
          X509.Private_key.encode_pem (`RSA private_key) );
      ];
    public_key;
    second = None;
    served = Dynarray.create ();
  }

(* The second knowledge base: another domain, a gateway and an issuer of
   its own, the worker's key held there on [second_worker_client]. Made when
   a case first asks for it, and kept for the file's other cases. *)
let second t =
  match t.second with
  | Some kb -> kb
  | None ->
      let kb =
        stand_in ~gateway:t.gateway
          (Protocol.kb_identity second_kb)
          ~client:second_worker_client ~called:second_worker_called t.public_key
      in
      t.second <- Some kb;
      kb

(* An entry of a knowledge base's engines: [engine], used for [jobs], on the
   stand-in of its provider. An Anthropic engine's entry names the variable
   its key is in. *)
let entry t engine jobs =
  `Assoc
    ([
       ( "engine",
         `Assoc
           [ ("provider", str engine.provider); ("model", str engine.model) ] );
       ("jobs", `List jobs);
     ]
    @
    if engine.provider = "anthropic" then
      [
        ("baseUrl", str t.anthropic.origin);
        ("apiKeyEnv", str anthropic_key_variable);
      ]
    else [ ("baseUrl", str t.ollama.origin) ])

(* An entry of a knowledge base's engines that reads files of [types] for their
   text. *)
let reader types = `Assoc [ ("reads", `List (List.map str types)) ]

(* What a knowledge base's worker runs unless a case says otherwise: one
   engine, the first, used for every job a model does. *)
let everything t =
  [
    entry t (List.hd ollama_engines) (Dispatcher_world.every_job_of_a_model ());
  ]

(* A worker's configuration document, serving [knowledge_bases]. *)
let settings t knowledge_bases =
  `Assoc
    [
      ("knowledgeBases", `List knowledge_bases);
      ("modelCatalogue", str t.catalogue);
      ("port", `Int (Net.free_port ()));
      ("logLevel", str "info");
      ("logFormat", str "json");
    ]

(* A launch of a worker of this world's knowledge base, for a case that
   must change it: the gateway is dialled directly. *)
let launch t =
  Worker_service.launched ~command:t.command
    ~settings:
      (settings t
         [ configuration t.own (World.origin t.own.world) (everything t) ])
    t.env

(* Start a worker that must refuse to start. *)
let refused ?timeout launch = Worker_service.refused ?timeout launch

(* [base] with [changes] over it: a variable with a value is set, one with
   none is withheld. *)
let changed_env base changes =
  List.filter (fun (name, _) -> not (List.mem_assoc name changes)) base
  @ List.filter_map
      (fun (name, value) -> Option.map (fun v -> (name, v)) value)
      changes

(* Start a worker serving this world's knowledge base, with [engines] there,
   and each of [serving] after it, behind a recording proxy in front of each
   gateway, and go on without waiting for its health. A knowledge base of
   [serving] is signed in at as its client unless an entry names another.
   [document] changes the settings before it starts. It is stopped when the
   case ends. Each variable its document names for a key holds the stand-in
   Anthropic's. [path] is the PATH it is started with, where a case has it find
   another program than its image's. *)
let spawn ?engines ?(serving = []) ?(env = []) ?(unlisted = [])
    ?(document = Fun.id) ?path t =
  let own = Client_proxy.start (World.origin t.own.world) in
  let proxies = ref [ (t.own, own) ] in
  try
    let entries =
      configuration t.own own.origin
        (match engines with Some e -> e | None -> everything t)
      :: List.map
           (fun (kb, engines, client) ->
             let proxy = Client_proxy.start (World.origin kb.world) in
             proxies := !proxies @ [ (kb, proxy) ];
             configuration ?client kb proxy.origin engines)
           serving
    in
    let settings = document (settings t entries) in
    let keys =
      List.map
        (fun variable -> (variable, Some t.anthropic.api_key))
        (Worker_service.named settings)
    in
    let worker =
      Worker_service.spawn
        {
          (Worker_service.launched ~unlisted ~command:t.command ~settings
             (changed_env t.env (keys @ env)))
          with
          path;
        }
    in
    let served = { worker; proxy = own; proxies = !proxies } in
    Dynarray.add_last t.served served;
    served
  with failure ->
    List.iter (fun (_, proxy) -> Client_proxy.close proxy) !proxies;
    raise failure

(* Start a worker as [spawn] does, and wait for its health. *)
let start ?engines ?serving ?env ?unlisted ?document ?path t =
  let served = spawn ?engines ?serving ?env ?unlisted ?document ?path t in
  Worker_service.healthy served.worker;
  served

(* ── The end of a case ──────────────────────────────────────────────── *)

(* What a failing case shows: every worker's transcript at each knowledge
   base, what it wrote, what its providers were asked, and each knowledge
   base's record, dispatcher and gateway. *)
let account t =
  let abandoned (request : Serve.request) =
    if request.abandoned then " (abandoned)" else ""
  in
  String.concat "\n"
    (List.concat_map
       (fun served ->
         List.concat_map
           (fun (kb, _) ->
             Printf.sprintf "  the worker asked %s's gateway:" (domain kb)
             :: served_account (at served kb))
           served.proxies
         @ "  the worker wrote:"
           :: List.map
                (fun line -> "    " ^ line)
                (Process.tail 80 served.worker.process))
       (Dynarray.to_list t.served)
    @ "  the stand-in Ollama was asked:"
      :: List.map
           (fun (body, request) ->
             "    " ^ Yojson.Safe.to_string body ^ abandoned request)
           (Dynarray.to_list t.ollama.generations)
    @ "  the stand-in Anthropic was asked:"
      :: List.map
           (fun (r : Anthropic.request) ->
             Printf.sprintf "    %s %s %s%s" r.meth r.path
               (Yojson.Safe.to_string (Option.value r.body ~default:`Null))
               (abandoned r.served))
           (Dynarray.to_list t.anthropic.requests)
    @ kb_account t.own
    @ match t.second with Some kb -> kb_account kb | None -> [])

(* Stop every worker the case started and forget what the case scripted:
   what went wrong that no case may let pass. That is a request of a
   gateway that it refused, unless [allow_refused], a request of a provider
   no case scripted, and what each knowledge base's [forget] returns. *)
let settle ?(allow_refused = false) t =
  let workers = Dynarray.to_list t.served in
  Dynarray.clear t.served;
  let refusals =
    List.concat_map
      (fun served ->
        let refusals =
          if allow_refused then []
          else
            List.concat_map
              (fun (kb, _) -> refused_requests (at served kb))
              served.proxies
        in
        ignore (Worker_service.stop served.worker : int option);
        List.iter (fun (_, proxy) -> Client_proxy.close proxy) served.proxies;
        refusals)
      workers
  in
  let violations =
    refusals
    @ Dynarray.to_list t.ollama.violations
    @ Dynarray.to_list t.anthropic.violations
    @ forget t.own
    @ match t.second with Some kb -> forget kb | None -> []
  in
  Ollama.reset t.ollama;
  Anthropic.reset t.anthropic;
  violations

let close t =
  ignore (settle ~allow_refused:true t : string list);
  Ollama.close t.ollama;
  Anthropic.close t.anthropic;
  Option.iter (fun kb -> World.close kb.world) t.second;
  World.close t.own.world

(* The end of a case: its account shown when it failed or settling found
   anything, and a failure when settling found anything. *)
let end_case ?allow_refused t body =
  World.end_case
    ~account:(fun () -> account t)
    ~settle:(fun () -> settle ?allow_refused t)
    body
