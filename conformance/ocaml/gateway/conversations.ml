(* Conversations through the gateway (TRANSPORT-HTTP.md, EVENT-BUS.md): a
   message with its turn, and a text given to a model, go to the Archivist as
   they came, for the principal the gateway verified; a conversation and a run
   are read as it answers them; and a tool call with an argument under a name
   a credential goes by is refused before anyone hears of it. *)

open Xynolog_conformance
open Support
open Case

let turn_route = "/conversations/{conversationId}/turns/{turnId}"
let given_route = "/given-texts"
let conversation_route = "/conversations/{conversationId}"
let run_route = "/conversations/{conversationId}/runs/{runId}"

let form ?file fields =
  List.map (fun (name, value) -> Call.Field (name, value)) fields
  @
  match file with
  | Some bytes ->
      [
        Call.File
          { name = "file"; filename = "said"; media = "text/plain"; bytes };
      ]
  | None -> []

let message =
  [
    ("name", "An answer");
    ("format", "text/markdown");
    ("priorTurnId", "t-1");
    ("runId", "r-1");
    ("instrument", {|[{"name":"a-model","settings":{"temperature":0}}]|});
  ]

(* Each upload: what it is, its route, how it is sent, and its fields. *)
let uploads (w : World.t) token =
  [
    ( "a message",
      "PUT",
      turn_route,
      (fun parts -> World.say w token "c-1" "t-2" parts),
      message );
    ( "a text given to a model",
      "POST",
      given_route,
      (fun parts -> World.give w token parts),
      [ ("madeAs", "instructions") ] );
  ]

let last (calls : _ Dynarray.t) = Dynarray.get calls (Dynarray.length calls - 1)

let forwarded (w : World.t) =
  let token = World.person w "speaker" in
  List.iter
    (fun (what, meth, route, send, fields) ->
      let bytes = "Said, \xc3\xa9 and all\r\n\n" in
      let reply = send (form ~file:bytes fields) in
      status what 202 reply;
      conforms meth route reply;
      let said = last w.archivist.said in
      Check.equal (what ^ ": its answer")
        (`Assoc [ ("resourceId", `String said.said_id) ])
        (Option.get reply.json);
      Check.that
        (what ^ ": the Archivist was sent the fields as given")
        (List.sort compare said.said_fields = List.sort compare fields);
      Check.that
        (what ^ ": the Archivist was sent every byte")
        (said.said_file = bytes);
      Check.that
        (what ^ ": it is the sender's")
        (said.said_by = World.person_did w "speaker");
      let call = last w.archivist.calls in
      Check.that
        (what ^ ": the path is the one it was sent to")
        (call.path = said.said_at
        && Protocol.route Archivist meth call.path <> None);
      Check.that
        (what ^ ": it is sent on under no key and with no roles")
        (Http.Header.get call.headers "idempotency-key" = None
        && Http.Header.get call.headers "xynolog-roles" = None);
      Check.that
        (what ^ ": the gateway called the Archivist as itself")
        (azp call = Some World.gateway_client))
    (uploads w token)

let refused_by_the_archivist (w : World.t) =
  let token = World.person w "speaker" in
  List.iter
    (fun (what, meth, route, send, fields) ->
      let malformed = send (form fields) in
      status (what ^ " with no bytes") 400 malformed;
      conforms meth route malformed;
      List.iter
        (fun (code, reason) ->
          with_mode
            ~set:(fun () ->
              w.archivist.mode.refuse_uploads <- Some (code, reason))
            ~reset:(fun () -> w.archivist.mode.refuse_uploads <- None)
            (fun () ->
              let reply = send (form ~file:"said" fields) in
              status (what ^ ": " ^ reason) code reply;
              conforms meth route reply;
              Check.equal (what ^ ": the error") (`String reason)
                (`String (error_of reply))))
        ((if route = turn_route then
            [ (409, "Turn t-1 is not in the conversation") ]
          else [])
        @ [ (422, "Recorded as another"); (500, "It could not be stored") ]);
      with_mode
        ~set:(fun () -> w.archivist.mode.refuses_gateway <- true)
        ~reset:(fun () -> w.archivist.mode.refuses_gateway <- false)
        (fun () ->
          let reply = send (form ~file:"said" fields) in
          status (what ^ " the Archivist cannot take") 503 reply;
          conforms meth route reply))
    (uploads w token)

(* A conversation with one open run, as the Archivist answers it. *)
let held did =
  let by = `Assoc [ ("@type", `String "Person"); ("@id", `String did) ] in
  let at = `String "2026-01-01T00:00:00.000Z" in
  let run =
    [
      ("runId", `String "r-1");
      ("answersTurnId", `String "t-1");
      ("given", `List []);
      ("shownFromTurnId", `String "t-1");
      ("by", by);
      ("started", at);
      ("state", `String "open");
    ]
  in
  ( `Assoc
      [
        ("conversationId", `String "c-1");
        ("title", `String "Asked");
        ( "turns",
          `List
            [
              `Assoc
                [
                  ("turnId", `String "t-1");
                  ( "message",
                    `Assoc
                      [
                        ("resourceId", `String "res-1");
                        ("contentChecksum", `String (String.make 64 'a'));
                      ] );
                  ("by", by);
                  ("added", at);
                ];
            ] );
        ("runs", `List [ `Assoc run ]);
      ],
    `Assoc
      [
        ("conversationId", `String "c-1");
        ("run", `Assoc run);
        ("steps", `List []);
      ] )

(* [reply] must be the gateway's refusal [name], filled. *)
let refused what ?(fill = []) name (reply : Call.reply) =
  status what (Protocol.message name).status reply;
  Check.equal what
    (`String (Protocol.message_text ~fill name))
    (`String (error_of reply))

let read (w : World.t) ?token route fill =
  Call.call ?token (World.origin w) "GET"
    (Protocol.path_of Gateway "GET" route fill)

let read_through (w : World.t) =
  let token = World.person w "reader" in
  let conversation, run = held (World.person_did w "speaker") in
  Hashtbl.replace w.archivist.conversations "c-1" conversation;
  Hashtbl.replace w.archivist.runs ("c-1", "r-1") run;
  let c id = ("conversationId", id) and r id = ("runId", id) in
  List.iter
    (fun (what, route, fill, held) ->
      let reply = read w ~token route fill in
      status what 200 reply;
      conforms "GET" route reply;
      Check.equal what held (Option.get reply.json);
      Check.equal
        (what ^ ": its cache-control")
        (`String "no-cache")
        (`String (required_header "cache-control" reply));
      let unsigned = read w route fill in
      status (what ^ ", asked by nobody") 401 unsigned)
    [
      ("the conversation", conversation_route, [ c "c-1" ], conversation);
      ("the run", run_route, [ c "c-1"; r "r-1" ], run);
    ];
  (* An id is its beginner's to choose, and none is the address of anything
     else. *)
  List.iter
    (fun id ->
      let conversation =
        match conversation with
        | `Assoc fields ->
            `Assoc
              (("conversationId", `String id)
              :: List.remove_assoc "conversationId" fields)
      in
      Hashtbl.replace w.archivist.conversations id conversation;
      let what = "the conversation " ^ id in
      let reply = read w ~token conversation_route [ c id ] in
      status what 200 reply;
      Check.equal what conversation (Option.get reply.json))
    [ "given"; "turns"; "runs" ];
  let missing what name route fill ~asks =
    let asked = Dynarray.length w.archivist.calls in
    let reply = read w ~token route fill in
    refused what name reply;
    conforms "GET" route reply;
    Check.equal
      (what ^ ": the Archivist's calls")
      (`Int (if asks then 1 else 0))
      (`Int (Dynarray.length w.archivist.calls - asked))
  in
  missing "a conversation that is not there" "conversation-not-found"
    conversation_route
    [ c "c-2" ]
    ~asks:true;
  missing "a run of one that is not there" "conversation-not-found" run_route
    [ c "c-2"; r "r-1" ]
    ~asks:true;
  missing "a run that is not there" "run-not-found" run_route
    [ c "c-1"; r "r-2" ]
    ~asks:true;
  (* What is no id names nothing, and the Archivist is not asked. *)
  missing "what is no conversation's id" "conversation-not-found"
    conversation_route
    [ c "c.1" ]
    ~asks:false;
  missing "an id with a capital" "conversation-not-found" conversation_route
    [ c "C-1" ]
    ~asks:false;
  missing "a name Windows keeps for itself" "conversation-not-found"
    conversation_route
    [ c "con" ]
    ~asks:false;
  missing "what is no run's id" "run-not-found" run_route
    [ c "c-1"; r "r.1" ]
    ~asks:false;
  List.iter
    (fun (conversation, turn, name) ->
      let asked = Dynarray.length w.archivist.calls in
      let reply =
        World.say w token conversation turn (form ~file:"said" message)
      in
      refused
        ("a turn at " ^ conversation ^ ", " ^ turn)
        "not-an-id" reply
        ~fill:[ ("name", name) ];
      conforms "PUT" turn_route reply;
      Check.equal "the Archivist's calls" (`Int asked)
        (`Int (Dynarray.length w.archivist.calls)))
    [
      ("c.1", "t-1", "conversationId");
      ("C-1", "t-1", "conversationId");
      ("con", "t-1", "conversationId");
      ("c-1", "t.1", "turnId");
    ]

(* The names are the ones an Instrument's settings refuse. The refusal says
   the name, and neither it nor any relayed frame the value. *)
let no_credential (w : World.t) =
  let token = World.person w "caller" in
  let channel = "conversation:call-tools" in
  let watcher =
    World.subscribe w (World.person w "watcher")
      (Bus_stream.subscribe_body ~client_id:(Fresh.uuid ()) ~global:[ channel ]
         ())
  in
  let secret = `String Instruments.unrepeated in
  let emit arguments =
    World.emit w token
      (`Assoc
         [
           ("channel", `String channel);
           ( "payload",
             `Assoc
               [
                 ("conversationId", `String "c-1");
                 ("runId", `String "r-1");
                 ( "calls",
                   `List
                     [
                       `Assoc
                         [
                           ("callId", `String "k-1");
                           ("tool", `String "fetch");
                           ("arguments", `Assoc arguments);
                         ];
                     ] );
               ] );
         ])
  in
  List.iter
    (fun name ->
      List.iter
        (fun (where, arguments) ->
          let what = name ^ " " ^ where in
          let reply = emit arguments in
          status what 400 reply;
          conforms "POST" "/bus/emit" reply;
          Check.contains_text (what ^ ": the refusal") name reply.text;
          Check.that
            (what ^ ": the refusal does not say the value")
            (not
               (Re.execp
                  (Re.compile (Re.str Instruments.unrepeated))
                  reply.text)))
        [
          ("itself an argument", [ (name, secret) ]);
          ( "in an object in a list",
            [
              ( "requests",
                `List [ `Assoc [ ("headers", `Assoc [ (name, secret) ]) ] ] );
            ] );
        ])
    (Instruments.refused_names ());
  (* The value of any other argument is its sender's own to say. *)
  let allowed =
    [
      ("tokens", `Int 5);
      ("query", `String "password");
      ("filters", `Assoc [ ("secrets", `List [ `Null; `Bool true ]) ]);
    ]
  in
  status "arguments under other names" 202 (emit allowed);
  let relayed = Bus_stream.frame watcher channel in
  Check.equal "the first relayed" (`Assoc allowed)
    (Check.at
       (List.hd (Check.list relayed.payload [ "calls" ]))
       [ "arguments" ])

let tests implementations =
  World.each_plane ~make:(plain implementations) ~world:Fun.id
    ~close:World.close "conversations"
    [
      case
        "a message with its turn, and a text given to a model, go to the \
         Archivist whole, for the one who sent them"
        forwarded;
      case
        "one that cannot be recorded is refused as the Archivist refuses it, \
         and one the Archivist cannot take is a 503"
        refused_by_the_archivist;
      case
        "a conversation and a run are what the Archivist answers, and what is \
         not there, or is no id, is refused"
        read_through;
      case
        "a tool call with an argument, at any depth, under a name a credential \
         goes by is refused, and its value is said to nobody"
        no_credential;
    ]
