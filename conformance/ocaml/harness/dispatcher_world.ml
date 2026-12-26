(* A dispatcher world: a dispatcher process and everything it meets. That is
   the trusted issuer, which admits the dispatcher's service account; a
   gateway on the in-process plane, the dispatcher's only route to the bus;
   a JetStream broker for its queue, fresh for every world, so the clocks a
   case sets are the ones the broker's objects are made with; and the
   Archivist, answering the two vocabulary reads job:create makes over the bus
   and those the Steward makes of the record's resources, and appending what
   becomes of a job to the log of its resource. The dispatcher's program holds
   the Steward too (STEWARD.md § Where it runs), so one is in every world: it
   asks for nothing unless a case puts something in the record.

   Cases meet the dispatcher as the bus does: as people, workers and
   sidecars emitting through the gateway and reading replies off their
   streams. Every frame those streams carry must be what the registry says
   its channel carries, and a case fails otherwise, whatever it was
   about. *)

(* The dispatcher's service account at the issuer. *)
let dispatcher_client = "xynolog-dispatcher"

(* What the Archivist answers the vocabulary reads with. *)
type vocabulary = {
  entity_types : string list;
  tag_schemas : Yojson.Safe.t list;
}

let vocabulary =
  let tag name description example =
    `Assoc
      [
        ("name", `String name);
        ("description", `String description);
        ("examples", `List [ `String example ]);
      ]
  in
  {
    entity_types = [ "Person"; "Place" ];
    tag_schemas =
      [
        `Assoc
          [
            ("id", `String "irac");
            ("name", `String "IRAC");
            ("description", `String "Issue, rule, application, conclusion");
            ("domain", `String "legal");
            ( "tags",
              `List
                [
                  tag "Issue" "The question the case turns on"
                    "Whether the contract was formed";
                  tag "Rule" "The law that governs it"
                    "An offer must be accepted";
                ] );
          ];
      ];
  }

let entity_types_read = "browse:entity-types-requested"
let tag_schemas_read = "browse:tag-schemas-requested"

(* The operations the registry says the dispatcher answers. *)
let operations () =
  List.filter
    (fun (op : Protocol.Registry.operations_item) ->
      match op.answered_by with Dispatcher -> true | _ -> false)
    (Protocol.tables ()).bus_registry.operations

(* The words of the dispatcher's refusal [name]
   (definitions/tables/dispatcher/messages.ml), its placeholders filled from
   [fill]. *)
let refusal name : Xynolog_protocol.Tables.Dispatcher_messages.refusals_item =
  match
    List.find_opt
      (fun (r : Xynolog_protocol.Tables.Dispatcher_messages.refusals_item) ->
        r.name = name)
      (Protocol.tables ()).dispatcher_messages.refusals
  with
  | Some r -> r
  | None ->
      failwith
        ("definitions/tables/dispatcher/messages.ml states no refusal " ^ name)

let refusal_text ?(fill = []) name =
  Protocol.fill_template (refusal name).message fill

let code_word =
  Xynolog_protocol.Tables.Dispatcher_messages.command_error_code_value

(* The error the dispatcher records itself
   (definitions/tables/dispatcher/messages.ml's errors) named [name]. *)
let error_row name : Xynolog_protocol.Tables.Dispatcher_messages.errors_item =
  match
    List.find_opt
      (fun (e : Xynolog_protocol.Tables.Dispatcher_messages.errors_item) ->
        e.name = name)
      (Protocol.tables ()).dispatcher_messages.errors
  with
  | Some e -> e
  | None ->
      failwith
        ("definitions/tables/dispatcher/messages.ml states no error " ^ name)

(* [x] as the shortest decimal that reads back as it, without a fraction
   when it is whole. *)
let shortest x =
  if Float.is_integer x then Printf.sprintf "%.0f" x
  else
    let rec at precision =
      let text = Printf.sprintf "%.*g" precision x in
      if precision >= 17 || float_of_string text = x then text
      else at (precision + 1)
    in
    at 1

(* Wait out a frame's handling, where a one-way frame has no reply to wait on,
   or nothing is to come of it. *)
let pause ?(seconds = 0.5) () = Run.sleep seconds

(* A worker's filter for mark jobs of one motivation, and for yield jobs that
   yield a resource. *)
let marks motivation =
  `Assoc
    [
      ("jobType", `String "mark");
      ("params", `Assoc [ ("motivation", `String motivation) ]);
    ]

let yields =
  `Assoc
    [
      ("jobType", `String "yield");
      ("params", `Assoc [ ("yields", `String "resource") ]);
    ]

(* The motivations a mark job has: those the spec tells MarkJobParams apart
   by. *)
let motivations () =
  match
    Option.bind (Protocol.json_of "components/schemas/MarkJobParams.json")
      (fun schema -> Protocol.at schema [ "discriminator"; "mapping" ])
  with
  | Some (`Assoc mapping) -> List.map fst mapping
  | _ -> failwith "MarkJobParams states no discriminator mapping"

(* A worker's filter for yield jobs that yield the anchored text of a file of
   [media_type]. *)
let texts media_type =
  `Assoc
    [
      ("jobType", `String "yield");
      ( "params",
        `Assoc
          [
            ("yields", `String "anchored-text");
            ("mediaType", `String media_type);
          ] );
    ]

(* The media types whose text is an anchored text a job yields. *)
let text_types () =
  match Protocol.json_of "components/schemas/DerivedTextMediaType.json" with
  | Some schema ->
      List.map Yojson.Safe.Util.to_string (Check.list schema [ "enum" ])
  | None -> failwith "the protocol has no DerivedTextMediaType"

(* Filters that between them take every job an engine with a model does. *)
let every_job_of_a_model () = List.map marks (motivations ()) @ [ yields ]

(* Filters that between them take every job. *)
let every_job () = every_job_of_a_model () @ List.map texts (text_types ())

let text json path =
  match Check.at json path with
  | `String s -> s
  | other ->
      failwith
        (Printf.sprintf "%s at %s is not text" (Check.shown other)
           (String.concat "." path))

(* The filter that takes jobs like [job]: its type, and what tells jobs of that
   type apart. *)
let filter_of job =
  let param name = text job [ "params"; name ] in
  match text job [ "metadata"; "type" ] with
  | "mark" -> marks (param "motivation")
  | _ -> (
      match param "yields" with
      | "anchored-text" -> texts (param "mediaType")
      | _ -> yields)

(* A reply to a correlated request. *)
type answer = { ok : bool; channel : string; payload : Yojson.Safe.t }

(* What an operation answered with. *)
let response answer path = Check.at answer.payload ("response" :: path)

(* A job's id, as every copy of the job has it. *)
let id_of job = text job [ "metadata"; "id" ]
let code_of answer = Protocol.at answer.payload [ "code" ]
let message_of answer = Protocol.at answer.payload [ "message" ]

(* How the Archivist meets what the dispatcher has it append. *)
type meeting =
  | Appends  (** As it should. *)
  | Refuses of string  (** It cannot write: nothing is, and it says so. *)
  | Unheard  (** It is written, and the answer reaches nobody. *)
  | Silent  (** Nothing is written, and nothing answered. *)

type t = {
  world : World.t;
  mutable broker : Nats.broker;
  env : (string * string) list;
      (** The dispatcher's environment: its service account, the broker's
          credentials when named, and what the world was given. *)
  mutable dispatcher : Dispatcher.t;
  proxy : Client_proxy.t option;
      (** Between the dispatcher and its gateway, in a world made with one. *)
  observer : Bus_stream.t;  (** Every job:announce the bus carried. *)
  asked_of_it : (string, int) Hashtbl.t;
      (** How many times the Archivist was asked each thing it is asked. *)
  mutable archivist : World.responder option;  (** Absent while it is away. *)
  record : Record_standin.t;  (** What it answers of, and writes to. *)
  mutable meets : Yojson.Safe.t -> meeting;
      (** How it meets each job:append, by its payload. *)
  unfinished : (string, unit) Hashtbl.t;
      (** The jobs this world's cases asked for that may wait yet. *)
}

(* A participant on the bus: a person, a worker or a sidecar, subscribed to
   the replies of the dispatcher's operations under its own client id, and
   to any channel it names. *)
type client = {
  dw : t;
  token : string;
  did : string;
  client_id : string;
  stream : Bus_stream.t;
  mutable said : int;  (** How often it has said which workers it runs. *)
}

(* A job in somebody's hands, as they were given it. *)
type held = {
  holder : client;
  id : string;
  attempt : int;
  job : Yojson.Safe.t;
  context : Yojson.Safe.t option;
      (** What it is to make a resource from, beside the job. *)
}

let settings t = t.dispatcher.launch.document
let timing t name = Dispatcher.clock (settings t) name

let client t token did channels =
  let replies =
    List.concat_map
      (fun (op : Protocol.Registry.operations_item) ->
        [ op.result; op.failure ])
      (operations ())
  in
  let client_id = Fresh.uuid () in
  let stream =
    World.subscribe t.world token
      (Bus_stream.subscribe_body ~client_id ~global:(replies @ channels) ())
  in
  Bus_stream.hold_to_registry stream;
  { dw = t; token; did; client_id; stream; said = 0 }

(* A person, signed in at the issuer. *)
let person ?(channels = []) t sub =
  client t (World.person t.world sub) (World.person_did t.world sub) channels

(* A worker's account: a software agent's, which holds no role. *)
let worker ?(channels = []) t model =
  let token, did = World.worker t.world model in
  client t token did channels

(* A sidecar: a software agent holding the service role. *)
let sidecar ?(channels = []) t model =
  let token, did = World.agent t.world model in
  client t token did channels

(* Emit a frame, uncorrelated unless given a correlationId; the gateway must
   accept it. *)
let emit ?correlation_id c channel payload =
  let reply =
    World.emit c.dw.world c.token
      (`Assoc
         ([ ("channel", `String channel); ("payload", payload) ]
         @
         match correlation_id with
         | Some id ->
             [
               ("correlationId", `String id); ("clientId", `String c.client_id);
             ]
         | None -> []))
  in
  if reply.status <> 202 then
    failwith
      (Printf.sprintf "the gateway refused %s: %d %s" channel reply.status
         (Call.shown reply.text))

(* Emit a frame and answer what the gateway said of it at its door: 202 when
   it took the frame, and its refusal when the payload is not what the
   channel's schema states. *)
let offered c channel payload =
  World.emit c.dw.world c.token
    (`Assoc [ ("channel", `String channel); ("payload", payload) ])

(* Emit [operation] with a fresh correlationId and read its one reply. *)
let request ?(timeout = 10.0) c operation payload =
  let op = Protocol.operation_for operation in
  let correlation_id = Fresh.uuid () in
  let from = Dynarray.length c.stream.messages in
  emit ~correlation_id c operation payload;
  let message =
    Bus_stream.next ~timeout ~from c.stream ("a reply to " ^ operation)
      (fun m ->
        match m.frame with
        | Some f ->
            f.correlation_id = Some correlation_id
            && (f.channel = op.result || f.channel = op.failure)
        | None -> false)
  in
  let frame = Option.get message.frame in
  {
    ok = frame.channel = op.result;
    channel = frame.channel;
    payload = frame.payload;
  }

let refused_with what answer =
  failwith
    (Printf.sprintf "%s was refused: %s" what (Check.shown answer.payload))

(* A job as a job:create describes it: a mark job, and one for a text, name
   their resource; one that makes a resource names its context, in [params]. *)
let description ?resource_id job_type params =
  `Assoc
    ([ ("jobType", `String job_type); ("params", params) ]
    @
    match resource_id with
    | Some id -> [ ("resourceId", `String id) ]
    | None -> [])

(* Ask for a job, under [key] when a case asks for one again, and of [asked_of]
   by name when it says who. The world keeps the id of one that was admitted,
   to cancel it once its case is over. *)
let create ?key ?asked_of ?resource_id c job_type params =
  let answer =
    request c "job:create"
      (`Assoc
         ([
            ("key", `String (Option.value key ~default:(Fresh.uuid ())));
            ("job", description ?resource_id job_type params);
          ]
         @
         match asked_of with
         | Some did -> [ ("askedOf", `String did) ]
         | None -> []))
  in
  if answer.ok then
    Hashtbl.replace c.dw.unfinished (id_of (response answer [])) ();
  answer

(* Ask for a job the dispatcher must admit, and answer the job. *)
let asked_for ?key ?asked_of ?resource_id c job_type params =
  let answer = create ?key ?asked_of ?resource_id c job_type params in
  if not answer.ok then refused_with "job:create" answer;
  response answer []

(* The same, and answer its id. *)
let created ?key ?asked_of ?resource_id c job_type params =
  id_of (asked_for ?key ?asked_of ?resource_id c job_type params)

(* Ask for a job as a rule does, by job:ask: the job [job_id], for [requester],
   by [rule], of what a job:create would say. [c] must be a service. *)
let ask c ~job_id ~requester ~rule job =
  let answer =
    request c "job:ask"
      (`Assoc
         [
           ("jobId", `String job_id);
           ("requester", `String requester);
           ("rule", `String rule);
           ("job", job);
         ])
  in
  if answer.ok then Hashtbl.replace c.dw.unfinished job_id ();
  answer

(* ── Taking a job, and ending an attempt at it ─────────────────────── *)

(* A worker as its account lists it: what it takes, and the [id] it claims by,
   unless it takes nothing now. *)
let entry ?id accepts =
  `Assoc
    ((match id with Some id -> [ ("id", `String id) ] | None -> [])
    @ [ ("accepts", `List accepts) ])

(* Say that [c]'s account runs [workers] and no other, as the [number]th thing
   [c] says of it: the next, unless a case says one again. *)
let register ?number c workers =
  let number =
    match number with
    | Some number -> number
    | None ->
        c.said <- c.said + 1;
        c.said
  in
  request c "job:register-workers"
    (`Assoc
       [
         ("client", `String c.client_id);
         ("number", `Int number);
         ("workers", `List workers);
       ])

(* The same, which the dispatcher must take: what the account's workers hold. *)
let registered ?number c workers =
  let answer = register ?number c workers in
  if not answer.ok then refused_with "job:register-workers" answer;
  Check.list (response answer []) [ "held" ]

(* The worker [id] of [c]'s account asks for its next job. *)
let claim_by c id = request c "job:claim" (`Assoc [ ("worker", `String id) ])

(* A worker of its own claims for [c], one that takes [accepts]: the account
   says first that it runs that one. *)
let claim c accepts =
  let id = Fresh.uuid () in
  ignore (registered c [ entry ~id accepts ] : Yojson.Safe.t list);
  claim_by c id

(* What [c] was given in [answer], which says that the job is theirs. *)
let given c answer =
  let job = response answer [ "job" ] in
  {
    holder = c;
    id = id_of job;
    attempt =
      (match Check.at job [ "attempt" ] with
      | `Int n -> n
      | other -> failwith (Check.shown other ^ " is no attempt"));
    job;
    context = Protocol.at answer.payload [ "response"; "context" ];
  }

(* Claim a job the dispatcher must hand over. *)
let claimed c accepts =
  let answer = claim c accepts in
  if not answer.ok then refused_with "job:claim" answer;
  given c answer

(* Whether what was asked is so, and the job as it stands. *)
let accepted answer = response answer [ "accepted" ] = `Bool true
let job_in answer = response answer [ "job" ]

(* [what] was asked of the dispatcher, which must say that it is so: the job. *)
let must_accept what answer =
  if not answer.ok then refused_with what answer;
  if not (accepted answer) then
    failwith
      (Printf.sprintf "%s is not so: %s" what (Check.shown answer.payload));
  job_in answer

(* Take the job [job_id], whose last attempt that is over was [last_attempt]. *)
let take ?(last_attempt = 0) c job_id =
  request c "job:take"
    (`Assoc [ ("jobId", `String job_id); ("lastAttempt", `Int last_attempt) ])

(* Take one that the dispatcher must hand over. *)
let taken ?last_attempt c job_id =
  let answer = take ?last_attempt c job_id in
  ignore (must_accept "job:take" answer : Yojson.Safe.t);
  given c answer

(* How a word of [h]'s attempt names it. *)
let of_attempt h = [ ("jobId", `String h.id); ("attempt", `Int h.attempt) ]

(* Say that [h]'s attempt ended as [outcome], with [members] beside, by its
   holder unless a case has another say it. *)
let settle ?by h outcome members =
  request
    (Option.value by ~default:h.holder)
    "job:settle"
    (`Assoc (of_attempt h @ (("outcome", `String outcome) :: members)))

(* End [h]'s attempt so, which the dispatcher must take: the job. *)
let ends h outcome members =
  must_accept ("job:settle as " ^ outcome) (settle h outcome members)

let complete ?result h =
  ends h "completed"
    (match result with Some result -> [ ("result", result) ] | None -> [])

let fail ?(extra = []) h error =
  ends h "failed" (("error", `String error) :: extra)

let release ?(extra = []) h = ends h "released" extra
let percentage n = `Assoc [ ("percentage", `Int n) ]

let report_progress ?by h progress =
  emit
    (Option.value by ~default:h.holder)
    "job:report-progress"
    (`Assoc (of_attempt h @ [ ("progress", progress) ]))

let checkpoint ?by ?unit_cursors h completed_units =
  emit
    (Option.value by ~default:h.holder)
    "job:checkpoint"
    (`Assoc
       (of_attempt h
       @ [
           ( "completedUnits",
             `List (List.map (fun u -> `String u) completed_units) );
         ]
       @
       match unit_cursors with
       | Some cursors -> [ ("unitCursors", `Assoc cursors) ]
       | None -> []))

(* Ask for the job [job_id] to be stopped. *)
let stop c job_id =
  request c "job:cancel-requested" (`Assoc [ ("jobId", `String job_id) ])

(* The same, which the dispatcher must accept: the job. *)
let stopped c job_id = must_accept "job:cancel-requested" (stop c job_id)

(* ── Reading jobs ──────────────────────────────────────────────────── *)

let status c job_id =
  request c "job:status-requested" (`Assoc [ ("jobId", `String job_id) ])

(* The status of a job the dispatcher must know. *)
let status_of c job_id =
  let answer = status c job_id in
  if not answer.ok then refused_with "job:status-requested" answer;
  Check.at answer.payload [ "response" ]

let list c members = request c "job:list-requested" (`Assoc members)

(* A page of the queue's jobs, which the dispatcher must answer. [after] is
   the place it begins at. *)
let listed ?resource_id ?after c ~limit =
  let stated name = function Some value -> [ (name, value) ] | None -> [] in
  let answer =
    list c
      (stated "resourceId" (Option.map (fun id -> `String id) resource_id)
      @ stated "after" after
      @ [ ("limit", `Int limit) ])
  in
  if not answer.ok then refused_with "job:list-requested" answer;
  Check.at answer.payload [ "response" ]

let status_word s = text s [ "status" ]

(* The status word of a job the dispatcher must know, now. *)
let status_now c job_id = status_word (status_of c job_id)

(* Poll the status until [holds] accepts it. *)
let until ?(timeout = 10.0) c job_id what holds =
  Run.eventually what timeout (fun () ->
      let s = status_of c job_id in
      if holds s then Some s else None)

(* Poll until the job's status is [word]. *)
let until_status ?timeout c job_id what word =
  until ?timeout c job_id what (fun s -> status_word s = word)

(* ── Jobs as cases state them ──────────────────────────────────────── *)

let resource_id () = "res-" ^ Fresh.uuid ()

(* A resource as a gathered context describes one. *)
let descriptor_of resource_id =
  `Assoc
    [
      ("@context", `String "https://schema.org");
      ("@id", `String resource_id);
      ("name", `String "The source");
      ( "representations",
        `List
          [
            `Assoc
              [
                ("mediaType", `String "text/plain"); ("rel", `String "display");
              ];
          ] );
    ]

(* A gathered context with [focus], and nothing gathered around it. *)
let context_of focus =
  `Assoc
    [
      ("focus", focus);
      ("graph", `Assoc [ ("nodes", `List []); ("edges", `List []) ]);
      ("metadata", `Assoc []);
    ]

(* A yield job's params whose context focuses [resource_id], as
   gather.resource produces, with [extra] over them. *)
let generation ?(extra = []) resource_id =
  let given =
    [
      ("yields", `String "resource");
      ("title", `String "A generated resource");
      ( "storageUri",
        `String (Printf.sprintf "file://generated/%s.md" (Fresh.uuid ())) );
      ( "context",
        context_of
          (`Assoc
             [
               ("kind", `String "resource");
               ("resource", descriptor_of resource_id);
             ]) );
    ]
  in
  `Assoc (List.filter (fun (k, _) -> not (List.mem_assoc k extra)) given @ extra)

(* The params of a yield job that yields the anchored text of a PDF whose bytes
   have [checksum], with [extra] over them. *)
let text_of_a_pdf ?(checksum = String.make 64 'c') ?(extra = []) () =
  let given =
    [
      ("yields", `String "anchored-text");
      ("mediaType", `String "application/pdf");
      ("contentChecksum", `String checksum);
    ]
  in
  `Assoc (List.filter (fun (k, _) -> not (List.mem_assoc k extra)) given @ extra)

(* A job a case has running: a mark job of [params], which name its
   motivation, a yield job that yields a resource, or one that yields a PDF's
   anchored text. *)
type job = Mark of (string * Yojson.Safe.t) list | Yield | Text

let highlighting = Mark [ ("motivation", `String "highlighting") ]

(* A job somebody asked for, in a worker's hands. *)
type running = { creator : client; held : held }

(* ── The world ─────────────────────────────────────────────────────── *)

(* Wait until the dispatcher answers on the bus. Its health says the queue
   is connected and its handlers attached, not that its stream to the
   gateway is open; until it is, a request reaches no one. *)
let answering t =
  let probe = sidecar t "readiness" in
  Run.eventually "the dispatcher to answer on the bus" 20.0 (fun () ->
      let answer = status probe (Fresh.job_id ()) in
      if code_of answer = Some (`String (code_word Peer_unavailable)) then None
      else Some ())

(* Tell everyone of [event], as the Archivist does once it is recorded. *)
let tell t event =
  (match Record_standin.refusals event with
  | [] -> ()
  | refusals ->
      failwith
        ("a case tells of what no record holds: " ^ String.concat "; " refusals));
  let token, _ = World.agent t.world "archivist" in
  let reply =
    World.emit t.world token
      (`Assoc
         [ ("channel", `String (text event [ "type" ])); ("payload", event) ])
  in
  if reply.status <> 202 then
    failwith
      (Printf.sprintf "the gateway refused the record's event: %d %s"
         reply.status (Call.shown reply.text))

(* The Archivist's reply to the job:append of [payload], if it makes one. *)
let appended t payload =
  let written () =
    let event, reply = Record_standin.appended t.record payload in
    Option.iter (tell t) event;
    reply
  in
  match t.meets payload with
  | Appends -> written ()
  | Unheard ->
      ignore (written () : (string * Yojson.Safe.t) option);
      None
  | Silent -> None
  | Refuses why ->
      Some
        ( (Protocol.operation_for Record_standin.append_request).failure,
          `Assoc [ ("message", `String why) ] )

let start_archivist t vocabulary =
  let reads =
    [
      ( entity_types_read,
        `Assoc
          [
            ( "response",
              `Assoc
                [
                  ( "entityTypes",
                    `List
                      (List.map (fun e -> `String e) vocabulary.entity_types) );
                ] );
          ] );
      ( tag_schemas_read,
        `Assoc
          [
            ("response", `Assoc [ ("tagSchemas", `List vocabulary.tag_schemas) ]);
          ] );
    ]
  in
  let of_the_record =
    Record_standin.[ resource_read; resources_read; events_read ]
  in
  let responder =
    World.responder t.world
      ((Record_standin.append_request :: List.map fst reads) @ of_the_record)
      (fun frame ->
        Hashtbl.replace t.asked_of_it frame.channel
          (1
          + Option.value ~default:0
              (Hashtbl.find_opt t.asked_of_it frame.channel));
        match List.assoc_opt frame.channel reads with
        | Some payload ->
            Some ((Protocol.operation_for frame.channel).result, payload)
        | None when frame.channel = Record_standin.append_request ->
            appended t frame.payload
        | None -> Record_standin.answer t.record frame)
  in
  Bus_stream.hold_to_registry responder.stream;
  t.archivist <- Some responder

(* Take the Archivist off the bus, until [start_archivist]: whoever asks it is
   told that nobody answers. *)
let stop_archivist t =
  match t.archivist with
  | None -> failwith "the Archivist is away already"
  | Some responder ->
      Bus_stream.close responder.stream;
      t.archivist <- None;
      let asker = sidecar t "asker" in
      Run.eventually "the Archivist to be gone from the bus" 10.0 (fun () ->
          let operation = Protocol.operation_for entity_types_read in
          let correlation_id = Fresh.uuid () in
          let answers = client t asker.token asker.did [ operation.failure ] in
          emit ~correlation_id answers entity_types_read (`Assoc []);
          match
            Bus_stream.next ~timeout:1.0 answers.stream
              "a refusal of the Archivist's read" (fun m ->
                match m.frame with
                | Some f -> f.correlation_id = Some correlation_id
                | None -> false)
          with
          | _ -> Some ()
          | exception _ -> None)

(* [timing] changes the dispatcher's clocks over the quiet ones.
   [vocabulary] is what the Archivist answers of the knowledge base's
   vocabularies; with None the Archivist is absent. [credentials] are what the
   queue's broker admits alone, handed to the dispatcher by the variables its
   document names. [env] is more of its environment. [proxied] puts a proxy between the
   dispatcher and its gateway, for [refusing_announcements],
   [holding_announcements] and [without_gateway]. *)
let start ~gateway ~command ?(timing = []) ?(vocabulary = Some vocabulary)
    ?credentials ?(env = []) ?(proxied = false) () =
  let secret = Fresh.hex 24 in
  let world =
    World.create ~command:gateway
      ~accounts:[ (dispatcher_client, Issuer.service_account secret) ]
      In_process
  in
  let broker = Nats.start_broker ?credentials () in
  let proxy =
    if proxied then Some (Client_proxy.start (World.origin world)) else None
  in
  let reached_at =
    match proxy with Some proxy -> proxy.origin | None -> World.origin world
  in
  let user_env = "QUEUE_USER" and password_env = "QUEUE_PASSWORD" in
  let env =
    [
      ("XYNOLOG_OIDC_CLIENT_ID", dispatcher_client);
      ("XYNOLOG_OIDC_CLIENT_SECRET", secret);
    ]
    @ (match credentials with
      | Some { Nats.user; password } ->
          [ (user_env, user); (password_env, password) ]
      | None -> [])
    @ env
  in
  let document =
    `Assoc
      [
        ("kb", World.served world);
        ("gatewayUrl", `String reached_at);
        ("identity", `Assoc [ ("issuer", `String world.issuer.origin) ]);
        ( "queue",
          `Assoc
            ([ ("servers", `String broker.url) ]
            @
            match credentials with
            | Some _ ->
                [
                  ("userEnv", `String user_env);
                  ("passwordEnv", `String password_env);
                ]
            | None -> []) );
        ("port", `Int (Net.free_port ()));
        ( "timing",
          `Assoc
            (List.map
               (fun (name, quiet) ->
                 ( name,
                   `Int
                     (Option.value ~default:quiet (List.assoc_opt name timing))
                 ))
               Dispatcher.quiet_timing) );
        ("logLevel", `String "info");
        ("logFormat", `String "json");
      ]
  in
  List.iter
    (fun (name, _) ->
      if not (List.mem_assoc name Dispatcher.quiet_timing) then
        failwith ("the dispatcher has no clock " ^ name))
    timing;
  let observer_token, _ = World.agent world "observer" in
  let observer =
    World.subscribe ~standing:true world observer_token
      (Bus_stream.subscribe_body ~client_id:(Fresh.uuid ())
         ~global:[ "job:announce" ] ())
  in
  Bus_stream.hold_to_registry observer;
  let dispatcher =
    Dispatcher.start (Dispatcher.launched ~command ~document env)
  in
  let t =
    {
      world;
      broker;
      env;
      dispatcher;
      proxy;
      observer;
      asked_of_it = Hashtbl.create 8;
      archivist = None;
      record = Record_standin.make ();
      meets = (fun _ -> Appends);
      unfinished = Hashtbl.create 64;
    }
  in
  Option.iter (start_archivist t) vocabulary;
  answering t;
  t

let reads t channel =
  Option.value ~default:0 (Hashtbl.find_opt t.asked_of_it channel)

(* ── What the record holds ─────────────────────────────────────────── *)

(* A resource of the record, a PDF unless [media_type] says otherwise, that
   [creator] is behind. Everyone is told of it unless [told] is false. *)
let recorded ?(told = true) ?media_type ?created ?has_text ?archived ?made_by
    ?copied_from ?(id = resource_id ()) t (creator : client) =
  let resource, event =
    Record_standin.put t.record ?media_type ?created ?has_text ?archived
      ?made_by ?copied_from ~creator:creator.did id
  in
  if told then tell t event;
  resource

(* The params of a job for the text of [resource] as it is now. *)
let text_of (resource : Record_standin.resource) =
  text_of_a_pdf ~checksum:resource.display.checksum ()

(* [resource] is given a text of the bytes of [checksum], those its display has
   now unless it is said. *)
let text_added ?(told = true) ?checksum t resource =
  let event = Record_standin.text_added ?checksum resource in
  if told then tell t event

(* The id of the [number]th job the rule for texts asks for, for a text of the
   bytes [resource]'s display has now. *)
let rules_job ?(number = 1) (resource : Record_standin.resource) =
  Rule_jobs.derived ~resource_id:resource.id ~checksum:resource.display.checksum
    number

(* The jobs the queue has for [resource], as a list gives them. *)
let jobs_of c (resource : Record_standin.resource) =
  Check.list (listed ~resource_id:resource.id c ~limit:200) [ "jobs" ]

(* What became of [job] by the log of its resource: its events, each its type
   and what it says, in the order of the log. *)
let log_of t job =
  let resource =
    Record_standin.resource_of_a_job t.record
      (text job [ "params"; "resourceId" ])
  in
  List.map
    (fun event -> (text event [ "type" ], Check.at event [ "payload" ]))
    (Record_standin.events_of resource (id_of job))

(* Have the Archivist meet each job:append as [how] says of its payload, while
   [body] runs. *)
let meeting t how body =
  t.meets <- how;
  Fun.protect ~finally:(fun () -> t.meets <- (fun _ -> Appends)) body

(* Have the record say from now on that [made] was made for the job [id]. *)
let makes t id made = Hashtbl.replace t.record.made id made

(* The record has no resource [id]. *)
let is_missing t id = Hashtbl.replace t.record.missing id ()

(* A job asked for by a person and claimed by a worker, who holds it. A mark job
   and one that yields a text are asked for on a fresh resource; one that yields
   a resource, on a context focusing one. *)
let running ?(job = highlighting) t =
  let creator = person t "creator" in
  let filter, worker_name =
    match job with
    | Yield -> (yields, "worker-yield")
    | Text -> (texts "application/pdf", "worker-text")
    | Mark params ->
        let motivation =
          match List.assoc_opt "motivation" params with
          | Some (`String m) -> m
          | _ -> failwith "a mark job's params name its motivation"
        in
        (marks motivation, "worker-" ^ motivation)
  in
  let worker = worker t worker_name in
  let job_id =
    match job with
    | Yield -> created creator "yield" (generation (resource_id ()))
    | Text ->
        created ~resource_id:(resource_id ()) creator "yield" (text_of_a_pdf ())
    | Mark params ->
        created ~resource_id:(resource_id ()) creator "mark" (`Assoc params)
  in
  let held = claimed worker [ filter ] in
  if held.id <> job_id then
    failwith
      (Printf.sprintf "the claim handed out %s, not the job just asked for, %s"
         held.id job_id);
  { creator; held }

(* The job:announce frames of [job_id] so far. *)
let announcing t job_id =
  List.filter
    (fun (f : Bus_stream.frame) ->
      Protocol.at f.payload [ "jobId" ] = Some (`String job_id))
    (Bus_stream.frames ~channel:"job:announce" t.observer)

(* The job as each job:announce of [job_id] so far says it stands, in the
   order they were heard. *)
let announcements t job_id =
  List.filter_map
    (fun (f : Bus_stream.frame) ->
      let job = Protocol.at f.payload [ "job" ] in
      Option.iter
        (fun job ->
          Check.equal "the job an announcement carries" (`String job_id)
            (`String (id_of job)))
        job;
      job)
    (announcing t job_id)

(* How many times the queue has been heard to let go of [job_id]. *)
let times_let_go t job_id =
  List.length
    (List.filter
       (fun (f : Bus_stream.frame) -> Protocol.at f.payload [ "job" ] = None)
       (announcing t job_id))

(* Wait until [job_id] is announced as [holds] accepts it. *)
let announced ?(timeout = 10.0) t job_id what holds =
  Run.eventually (Printf.sprintf "%s to be announced %s" job_id what) timeout
    (fun () -> List.find_opt holds (announcements t job_id))

(* Wait until [job_id] is announced once more than [before] times: the job, as
   that says it. *)
let announced_again ?(timeout = 10.0) t job_id ~before =
  Run.eventually (job_id ^ " to be announced again") timeout (fun () ->
      List.nth_opt (announcements t job_id) before)

let proxy_of t =
  match t.proxy with
  | Some proxy -> proxy
  | None -> failwith "this world's dispatcher reaches its gateway itself"

(* What [request] announces, if it is a job:announce. *)
let announced_by (request : Client_proxy.request) =
  match request.json with
  | Some json
    when Protocol.at json [ "channel" ] = Some (`String "job:announce") ->
      Protocol.at json [ "payload" ]
  | _ -> None

(* Have the gateway refuse every job:announce the dispatcher emits while
   [body] runs, in the words it refuses one who may not emit it. [body] is
   given what waits until an announcement of [job_id] that [holds] accepts
   has been refused. The world is one made [~proxied:true]. *)
let refusing_announcements t body =
  let proxy = proxy_of t in
  let refusal =
    Serve.json_reply 403
      (`Assoc
         [
           ( "error",
             `String
               (Protocol.message_text "emit-forbidden"
                  ~fill:
                    [
                      ("role", Protocol.service_role ());
                      ("channel", "job:announce");
                    ]) );
         ])
  in
  let refusing = ref true in
  Client_proxy.answer proxy
    (fun r -> !refusing && announced_by r <> None)
    refusal max_int;
  Fun.protect ~finally:(fun () -> refusing := false) @@ fun () ->
  body (fun job_id what holds ->
      ignore
        (Client_proxy.next proxy
           (Printf.sprintf "%s to be announced %s, and refused" job_id what)
           (fun r ->
             r.status = Some refusal.status
             &&
             match announced_by r with
             | Some payload ->
                 text payload [ "jobId" ] = job_id && holds payload
             | None -> false)
          : Client_proxy.request))

(* Keep every job:announce the dispatcher emits from the gateway while [body]
   runs, unanswered, and let them through after it. [body] is given what waits
   for one of [job_id] and answers each sent of it so far, in order. The world
   is one made [~proxied:true]. *)
let holding_announcements t body =
  let proxy = proxy_of t in
  let from = Dynarray.length proxy.requests in
  let sent job_id =
    List.filteri (fun nth _ -> nth >= from) (Dynarray.to_list proxy.requests)
    |> List.filter_map announced_by
    |> List.filter (fun payload -> text payload [ "jobId" ] = job_id)
  in
  Client_proxy.hold_requests proxy (fun r -> announced_by r <> None);
  Fun.protect ~finally:(fun () -> Client_proxy.release proxy) @@ fun () ->
  body (fun job_id ->
      Client_proxy.until proxy (job_id ^ " to be announced") (fun () ->
          match sent job_id with [] -> None | announced -> Some announced))

let start_again t document =
  t.dispatcher <- Dispatcher.start { t.dispatcher.launch with document };
  answering t

(* Start a dispatcher again, on the same broker and, unless [change] changes
   them, the same settings. *)
let restart_dispatcher ?(change = Fun.id) t =
  ignore (Dispatcher.stop t.dispatcher : int option);
  start_again t (change (settings t))

(* Kill the dispatcher without its shutdown, and start another on the same
   broker. *)
let crash_and_restart ?(change = Fun.id) t =
  Dispatcher.crash t.dispatcher;
  start_again t (change (settings t))

(* Start the dispatcher again on a broker that holds nothing, as it is when
   the queue's store is lost. *)
let with_a_new_queue t =
  let lost = t.broker in
  t.broker <- Nats.start_broker ();
  let servers = ("servers", `String t.broker.url) in
  restart_dispatcher t ~change:(function
    | `Assoc document ->
        `Assoc
          (List.map
             (function
               | "queue", `Assoc queue ->
                   ( "queue",
                     `Assoc (servers :: List.remove_assoc "servers" queue) )
               | member -> member)
             document)
    | other -> failwith (Check.shown other ^ " is no dispatcher's document"));
  Hashtbl.reset t.unfinished;
  Nats.stop_broker lost

(* Keep the dispatcher from its gateway while [body] runs, though everyone
   else still reaches it: every connection it holds is ended, and every new
   one refused. Then wait until it answers on the bus again. The world is one
   made [~proxied:true]. *)
let without_gateway t body =
  let proxy = proxy_of t in
  Client_proxy.down proxy;
  Fun.protect ~finally:(fun () -> Client_proxy.up proxy) body;
  answering t

(* Ask for a stop of every job a case of this world asked for and of every
   rule's, once each, so that no case's jobs are given to the next: a worker
   takes jobs by what they are, not by id. One that waits is cancelled, and one
   that somebody holds is nobody else's after that. The record is emptied first,
   so that no rule asks for more. While the Archivist is away no job can be
   given to anybody, or stopped. *)
let clear_pending t =
  Record_standin.empty t.record;
  let sweeper = sidecar t "sweeper" in
  let rec asked_by_a_rule after =
    let page = listed ?after sweeper ~limit:200 in
    List.iter
      (fun job ->
        if
          Protocol.at job [ "metadata"; "rule" ] <> None
          && status_word job = "pending"
        then Hashtbl.replace t.unfinished (id_of job) ())
      (Check.list page [ "jobs" ]);
    match Protocol.at page [ "next" ] with
    | Some _ as next -> asked_by_a_rule next
    | None -> ()
  in
  asked_by_a_rule None;
  let gone answer = code_of answer = Some (`String (code_word Not_found)) in
  if t.archivist <> None then
    List.iter
      (fun job_id ->
        let answer = stop sweeper job_id in
        if not (answer.ok || gone answer) then
          refused_with ("stopping " ^ job_id) answer)
      (List.of_seq (Hashtbl.to_seq_keys t.unfinished));
  Hashtbl.reset t.unfinished

let output t = Process.output t.dispatcher.process

(* The lines the dispatcher has written that hold each of [texts]. *)
let lines_with t texts =
  List.filter
    (fun line ->
      List.for_all (fun text -> Re.execp (Re.compile (Re.str text)) line) texts)
    (output t)

(* Wait until it has written one. *)
let logged ?(timeout = 10.0) t texts =
  Run.eventually
    ("a line of the log with " ^ String.concat " and " texts)
    timeout
    (fun () -> if lines_with t texts <> [] then Some () else None)

let close t =
  ignore (Dispatcher.stop t.dispatcher : int option);
  Option.iter Client_proxy.close t.proxy;
  World.close t.world;
  Nats.stop_broker t.broker
