(* Conversations (ARCHIVIST.md § Conversations, § The HTTP surface): what a
   turn, a run and its tool calls leave in the log and in the working tree,
   what is refused with nothing recorded, what is sent again, and what the
   Archivist answers of a conversation, before a restart and after it. That a
   conversation's stream is listed and read by position as any other is, is
   here too. *)

open Xynolog_conformance
open Support
open Case
open Conversing
module Cases = Xynolog_protocol.Tables.Archivist_conversation_file_cases

(* A new conversation's id. *)
let fresh () = Fresh.uuid ()
let ada w = World.person_did w.A.world "ada"
let said w ?(did = ada w) = Conversing.said w ~did
let given w ?(did = ada w) = Conversing.given w ~did
let instructions = "Answer from the knowledge base alone.\n"

let call ?(tool = "browse_resource") ?(arguments = []) id =
  `Assoc
    [ ("callId", str id); ("tool", str tool); ("arguments", `Assoc arguments) ]

let calls ?said id run calls =
  of_conversation id
    (ids (("runId", run) :: optional "said" said) @ [ ("calls", `List calls) ])

let result ?(outcome = "returned") ?(told = "Found one.") id run call =
  of_conversation id
    (ids
       [
         ("runId", run); ("callId", call); ("outcome", outcome); ("told", told);
       ])

let finish ?reason ?(outcome = "failed") id run =
  of_conversation id
    (ids ([ ("runId", run); ("outcome", outcome) ] @ optional "reason" reason))

let turn ?prior ?run id turn resource =
  of_conversation id
    (ids
       ([ ("turnId", turn); ("resourceId", resource) ]
       @ optional "priorTurnId" prior
       @ optional "runId" run))

let called id name = of_conversation id [ ("name", str name) ]
let start_run = "conversation:start-run"
let call_tools = "conversation:call-tools"
let return_tool = "conversation:return-tool"
let end_run = "conversation:end-run"
let add_turn = "yield:add-turn"
let name_it = "mark:name-conversation"

(* A command that must be recorded, or have been: its answer holds nothing. *)
let does client command payload =
  let answer = A.request client command payload in
  Check.equal (command ^ "'s answer") (`Assoc []) answer.payload;
  Check.that (command ^ " is recorded") answer.ok

(* Every stream but the principals', each with where it stands, and every
   file kept for conversations with its bytes. A principal's stream begins as
   they are first seen, whatever they ask. *)
let record w =
  let streams =
    List.filter_map
      (function
        | A.Principal _, _ -> None
        | stream, last -> Some (A.stream_name stream, `Int last))
      (A.streams w)
  in
  `Assoc
    [
      ("streams", `Assoc (sorted streams));
      ( "files",
        `Assoc
          (List.map
             (fun (path, bytes) -> (path, str bytes))
             (A.files_under
                (w.A.dirs.root // (A.layout ()).folder // "conversations"))) );
    ]

(* What [f] leaves the record as it was. *)
let unrecorded w what f =
  let before = record w in
  let answer = f () in
  Check.equal (what ^ ": the record") before (record w);
  answer

(* [command] must be refused in the words of [name], and leave no trace. *)
let refuses w client command name fill what payload =
  let answer = unrecorded w what (fun () -> A.request client command payload) in
  Check.that (what ^ " is refused") (not answer.ok);
  Check.equal what (refusal_body ~channel:command name fill) answer.payload

(* An upload must be refused so, and leave no trace. *)
let upload_refused w name fill what send =
  holds_http_error what name fill (unrecorded w what send)

let events w id = A.stored w (Conversation id)

let payloads events =
  `List (List.map (fun e -> Check.at e [ "payload" ]) events)

let answered what (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  json_of what reply

let conversation w id = answered "the conversation" (A.conversation w id)
let run_of w id run = answered "the run" (A.run w id run)

let at_checksum id content =
  `Assoc [ ("resourceId", str id); ("contentChecksum", str (A.sha256 content)) ]

let descriptor w id = Check.at (view w id) [ "resource" ]

(* ── What is recorded ───────────────────────────────────────────────── *)

(* A question, the run that answers it with one tool call, and the answer. *)
let exchange w =
  let c = fresh () and ada = A.person w "ada" in
  let pencil = made_with "A pencil" and model = made_with "qwen3.5:27b" in
  let question = "What did Bea write?\n" and answer = "One letter.\n" in
  let q = said w c "q" (message ~instrument:pencil "What did Bea") question in
  let given = given w "instructions" instructions in
  does ada start_run (said_with model (start ~given:[ given ] c "r"));
  let arguments =
    [ ("filters", `Assoc [ ("entityType", str "Letter"); ("limit", `Int 5) ]) ]
  in
  does ada call_tools
    (said_with model (calls ~said:"I will look." c "r" [ call ~arguments "k" ]));
  does ada return_tool (said_with (made_with "xynolog mcp") (result c "r" "k"));
  let a =
    said w c "a"
      (message ~prior:"q" ~run:"r" ~instrument:model "One letter")
      answer
  in
  (c, q, given, a, question, answer, arguments, pencil, model)

let recorded_as_it_happens w =
  let c, q, given, a, question, answer, arguments, pencil, model = exchange w in
  let stored = events w c in
  Check.equal "the conversation's events"
    (numbered_as
       [
         ("yield:turn-added", 1);
         ("conversation:run-started", 2);
         ("conversation:tools-called", 3);
         ("conversation:tool-returned", 4);
         ("yield:turn-added", 5);
       ])
    (numbered_events stored);
  Check.equal "what they say"
    (`List
       [
         of_conversation c
           [ ("turnId", str "q"); ("message", at_checksum q question) ];
         of_conversation c
           [
             ("runId", str "r");
             ("answersTurnId", str "q");
             ("given", `List [ at_checksum given instructions ]);
             ("shownFromTurnId", str "q");
           ];
         of_conversation c
           [
             ("runId", str "r");
             ("said", str "I will look.");
             ("calls", `List [ call ~arguments "k" ]);
           ];
         of_conversation c
           [
             ("runId", str "r");
             ("callId", str "k");
             ("outcome", str "returned");
             ("told", str "Found one.");
           ];
         of_conversation c
           [
             ("turnId", str "a");
             ("priorTurnId", str "q");
             ("message", at_checksum a answer);
             ("runId", str "r");
           ];
       ])
    (payloads stored);
  List.iter2
    (fun event instrument ->
      Check.equal "who sent it" (str (ada w)) (Check.at event [ "userId" ]);
      says "what it was done with" (Some instrument) event;
      lacks "a conversation's event" event [ "resourceId" ])
    stored
    [ pencil; model; model; made_with "xynolog mcp"; model ];
  List.iter
    (fun (id, name, format, made_as, uri, content) ->
      Check.equal (name ^ ": its events")
        (`List [ str "yield:created" ])
        (types_of (A.stored w (Resource id)));
      Check.matching (name ^ ": its creation")
        ([
           ("name", str name);
           ("format", str format);
           ("contentChecksum", str (A.sha256 content));
           ("contentByteSize", `Int (String.length content));
           ("storageUri", str uri);
           ("entityTypes", `List []);
           ("isDraft", `Bool false);
           ("madeAs", str made_as);
         ]
        @ attributed (person (ada w)) (person (ada w)))
        (Check.at (List.hd (A.stored w (Resource id))) [ "payload" ]);
      Check.equal
        (name ^ ": its description")
        (str made_as)
        (Check.at (descriptor w id) [ "madeAs" ]);
      Check.equal (name ^ ": its file") (str content)
        (str (A.read_file (A.content_path w uri)));
      Check.equal
        (name ^ ": its content over HTTP")
        (str content)
        (str (A.content w id).text))
    [
      ( q,
        "What did Bea",
        "text/markdown",
        "message",
        A.message_place w ~conversation:c q,
        question );
      ( a,
        "One letter",
        "text/markdown",
        "message",
        A.message_place w ~conversation:c a,
        answer );
      ( given,
        "Instructions",
        "text/plain",
        "instructions",
        A.given_place w (A.sha256 instructions),
        instructions );
    ]

(* The table's ids, facts and spellings. *)
let as_the_table_says w =
  let table = (Protocol.tables ()).archivist_conversation_file_cases in
  List.iter
    (fun (c : Cases.messages_item) ->
      Check.equal c.why (str c.resource_id)
        (str (said w c.conversation_id c.turn_id (message "Sent") c.why)))
    table.messages;
  List.iter
    (fun (c : Cases.given_item) ->
      let made_as = Cases.given_text_kind_value c.made_as in
      let id = given w made_as c.sent in
      Check.equal c.why (str c.resource_id) (str id);
      Check.equal (c.why ^ ": what is kept") (str c.kept)
        (str (A.content w id).text);
      Check.equal (c.why ^ ": its checksum") (str c.content_checksum)
        (str (A.sha256 c.kept));
      Check.matching (c.why ^ ": its creation")
        [
          ("name", str c.name);
          ("format", str c.format);
          ("storageUri", str (A.given_place w c.content_checksum));
          ("madeAs", str made_as);
        ]
        (Check.at (List.hd (A.stored w (Resource id))) [ "payload" ]))
    table.given

let branches w =
  let c = fresh () in
  let say = said w c in
  ignore (say "q" (message "First") "one\n" : string);
  ignore (say "b1" (message ~prior:"q" "One way") "two\n" : string);
  ignore (say "b2" (message ~prior:"q" "Another way") "three\n" : string);
  ignore (say "again" (message "Asked differently") "four\n" : string);
  Check.like "the turns"
    (`List
       [
         `Assoc [ ("turnId", str "q") ];
         `Assoc [ ("turnId", str "b1"); ("priorTurnId", str "q") ];
         `Assoc [ ("turnId", str "b2"); ("priorTurnId", str "q") ];
         `Assoc [ ("turnId", str "again") ];
       ])
    (Check.at (conversation w c) [ "turns" ]);
  let turns = Check.list (conversation w c) [ "turns" ] in
  List.iter
    (fun beginning ->
      lacks "a beginning" (List.nth turns beginning) [ "priorTurnId" ])
    [ 0; 3 ]

let already_there w =
  let c = fresh () and ada = A.person w "ada" in
  let content = "A generated summary.\n" in
  let id =
    A.created w ada.did (fields "A summary" "file://docs/a-summary.md") content
  in
  does ada add_turn (turn c "t" id);
  Check.equal "the turn"
    (`List
       [
         of_conversation c
           [ ("turnId", str "t"); ("message", at_checksum id content) ];
       ])
    (payloads (events w c));
  lacks "a resource that was there before" (descriptor w id) [ "madeAs" ];
  Check.equal "its events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)));
  Check.equal "the conversation's title" (str "A summary")
    (Check.at (conversation w c) [ "title" ])

(* One text, given to a model by two people in two conversations. *)
let given_once w =
  let bea = World.person_did w.A.world "bea" in
  let text = "Cite what you read.\n" in
  let first = given w "instructions" text in
  let again =
    unrecorded w "the text sent by another" (fun () ->
        given w ~did:bea "instructions" text)
  in
  Check.equal "the resource" (str first) (str again);
  List.iter
    (fun sub ->
      let client = A.person w sub and c = fresh () in
      ignore (said w ~did:client.did c "q" (message "Asked") (sub ^ "\n"));
      does client start_run (start ~given:[ first ] c "r");
      Check.equal (sub ^ "'s run")
        (`List [ at_checksum first text ])
        (Check.at (run_of w c "r") [ "run"; "given" ]))
    [ "ada"; "bea" ]

(* ── What is refused ────────────────────────────────────────────────── *)

(* A conversation with a question, an answer to it by a run that is over, a
   second question, and a run open on that. *)
let under_way w (client : A.client) =
  let c = fresh () in
  let say = said w ~did:client.did c in
  ignore (say "q" (message "First") "one\n" : string);
  does client start_run (start c "over");
  ignore (say "a" (message ~prior:"q" ~run:"over" "Answer") "two\n" : string);
  ignore (say "q2" (message ~prior:"a" "Second") "three\n" : string);
  does client start_run (start ~answers:"q2" ~from:"q" c "open");
  does client call_tools (calls c "open" [ call "k"; call "k2" ]);
  does client return_tool (result c "open" "k");
  c

let turns_refused w =
  let client = A.person w "ada" in
  let c = under_way w client in
  let resource =
    A.created w client.did (fields "Said" "file://docs/said.md") "said\n"
  in
  let missing = List.hd unused_ids in
  List.iter
    (fun (what, name, fill, prior, run) ->
      refuses w client add_turn name fill (what ^ ", on the bus")
        (turn ?prior ?run c "new" resource);
      upload_refused w "message-misplaced"
        [ ("refusal", refusal ~channel:add_turn name fill) ]
        (what ^ ", uploaded")
        (fun () ->
          A.say w ~principal:client.did c "new"
            (message ?prior ?run "New")
            "new\n"))
    [
      ( "a turn after one that is not there",
        "turn-not-found",
        [ ("turnId", "gone") ],
        Some "gone",
        None );
      ( "an answer of a run that is not there",
        "run-not-found",
        [ ("runId", "gone") ],
        Some "q2",
        Some "gone" );
      ( "a second answer of one run",
        "run-over",
        [ ("runId", "over") ],
        Some "q",
        Some "over" );
      ( "an answer after another turn than its question",
        "answer-elsewhere",
        [ ("turnId", "q2"); ("runId", "open") ],
        Some "a",
        Some "open" );
      ( "an answer after none",
        "answer-elsewhere",
        [ ("turnId", "q2"); ("runId", "open") ],
        None,
        Some "open" );
    ];
  let other = fresh () in
  refuses w client add_turn "turn-not-found"
    [ ("turnId", "q") ]
    "a turn after one of another conversation, in one that has not begun"
    (turn ~prior:"q" other "new" resource);
  refuses w client add_turn "message-not-found" []
    "a turn whose message is no resource" (turn c "new" missing)

(* An answer may come further on than next, as after a turn that was added
   while the model answered. *)
let answer_further_on w =
  let client = A.person w "ada" in
  let c = under_way w client in
  let say = said w c in
  ignore (say "meanwhile" (message ~prior:"q2" "Meanwhile") "m\n" : string);
  ignore
    (say "late" (message ~prior:"meanwhile" ~run:"open" "Late") "l\n" : string);
  Check.equal "the run" (str "answered")
    (Check.at (run_of w c "open") [ "run"; "state" ])

let runs_refused w =
  let client = A.person w "ada" in
  let c = under_way w client in
  let document =
    A.created w client.did (fields "Not given" "file://docs/plain.md") "plain\n"
  in
  let missing = List.hd unused_ids in
  ignore
    (said w c "side" (message ~prior:"q" "Another branch") "side\n" : string);
  List.iter
    (fun (what, name, fill, payload) ->
      refuses w client start_run name fill what payload)
    [
      ( "a run that answers no turn there is",
        "turn-not-found",
        [ ("turnId", "gone") ],
        start ~answers:"gone" c "new" );
      ( "a run shown a turn that is not there",
        "turn-not-found",
        [ ("turnId", "gone") ],
        start ~from:"gone" c "new" );
      ( "a run shown a turn of another branch",
        "shown-elsewhere",
        [ ("turnId", "side"); ("answersTurnId", "q2") ],
        start ~answers:"q2" ~from:"side" c "new" );
      ( "a run shown the calls of a turn after its own",
        "shown-elsewhere",
        [ ("turnId", "a"); ("answersTurnId", "q") ],
        start ~calls_from:"a" c "new" );
      ( "a run given a text the knowledge base lacks",
        "not-a-given-text",
        [ ("resourceId", missing) ],
        start ~given:[ missing ] c "new" );
      ( "a run given a document",
        "not-a-given-text",
        [ ("resourceId", document) ],
        start ~given:[ document ] c "new" );
    ];
  List.iter
    (fun (what, name, fill, command, payload) ->
      refuses w client command name fill what payload)
    [
      ( "a call in a run that is over",
        "run-over",
        [ ("runId", "over") ],
        call_tools,
        calls c "over" [ call "k9" ] );
      ( "a call in a run that is not there",
        "run-not-found",
        [ ("runId", "gone") ],
        call_tools,
        calls c "gone" [ call "k9" ] );
      ( "two calls of one id at once",
        "id-taken",
        [ ("kind", "call"); ("id", "k9") ],
        call_tools,
        calls c "open" [ call "k9"; call "k9" ] );
      ( "a result of a call that was not made",
        "call-not-found",
        [ ("runId", "open"); ("callId", "k9") ],
        return_tool,
        result c "open" "k9" );
      ( "a result in a run that is over",
        "run-over",
        [ ("runId", "over") ],
        return_tool,
        result c "over" "k" );
      ( "the end of a run that has its answer",
        "run-over",
        [ ("runId", "over") ],
        end_run,
        finish c "over" );
      ( "the end of a run that is not there",
        "run-not-found",
        [ ("runId", "gone") ],
        end_run,
        finish c "gone" );
    ]

(* Only a turn begins a conversation. *)
let not_begun w =
  let client = A.person w "ada" and c = fresh () in
  List.iter
    (fun (command, payload) ->
      refuses w client command "conversation-not-found" [] command payload)
    [
      (name_it, called c "Too soon");
      (start_run, start c "r");
      (call_tools, calls c "r" [ call "k" ]);
      (return_tool, result c "r" "k");
      (end_run, finish c "r");
    ]

(* A resource made for a conversation keeps its content, and is archived,
   annotated and copied as any other. *)
let content_fixed w =
  let client = A.person w "ada" and c = fresh () in
  let id = said w c "q" (message "Kept") "kept\n" in
  let text = given w "tool-definitions" "[]" in
  List.iter
    (fun (id, made_as, uri) ->
      refuses w client "yield:update" "content-fixed"
        [ ("resourceId", id); ("madeAs", made_as) ]
        ("new content for " ^ made_as)
        (new_content id uri (A.read_file (A.content_path w uri))))
    [
      (id, "message", A.message_place w ~conversation:c id);
      (text, "tool-definitions", A.given_place w (A.sha256 "[]"));
    ];
  ignore (A.ask client "mark:archive" (on id) : Yojson.Safe.t);
  Check.equal "an archived message" (`Bool true)
    (Check.at (descriptor w id) [ "archived" ]);
  Check.equal "its file" (str "kept\n") (str (A.content w id).text);
  Check.like "its turn"
    (`List
       [
         `Assoc
           [
             ("turnId", str "q"); ("message", `Assoc [ ("resourceId", str id) ]);
           ];
       ])
    (Check.at (conversation w c) [ "turns" ])

(* Only the Archivist says what a resource was made as. *)
let made_as_unclaimed w =
  let client = A.person w "ada" and c = fresh () in
  let claimed = ("madeAs", "message") in
  let uploaded =
    A.created w client.did
      (claimed :: fields "Claimed" "file://docs/claimed.md")
      "claimed\n"
  in
  let bytes = "claimed on the bus\n" in
  let uri = "file://docs/claimed-on-the-bus.md" in
  A.write w uri bytes;
  let created =
    A.string_member "resourceId"
      (A.ask client "yield:create"
         (`Assoc
            [
              ("name", str "Claimed on the bus");
              ("storageUri", str uri);
              ("contentChecksum", str (A.sha256 bytes));
              ("byteSize", `Int (String.length bytes));
              ("format", str "text/markdown");
              ("madeAs", str "message");
            ]))
  in
  let source = said w c "q" (message "Copied") "copied\n" in
  let token =
    A.string_member "token"
      (A.ask client "yield:clone-token-requested" (on source))
  in
  let copy =
    A.created w client.did
      (claimed :: ("cloneToken", token)
      :: fields "A copy" "file://docs/copy-of-a-message.md")
      "copied\n"
  in
  List.iter
    (fun (what, id) ->
      lacks what
        (Check.at (List.hd (A.stored w (Resource id))) [ "payload" ])
        [ "madeAs" ];
      lacks what (descriptor w id) [ "madeAs" ])
    [ ("an upload", uploaded); ("a command", created); ("a copy", copy) ]

let uploads_refused w =
  let c = fresh () and did = ada w in
  let say ?(principal = did) ?(conversation = c) ?(turn = "q") fields content ()
      =
    A.say w ~principal conversation turn fields content
  in
  upload_refused w "message-unattributed" [] "a message of nobody's" (fun () ->
      A.say w c "q" (message "Nobody's") "nobody's\n");
  upload_refused w "message-unsupported-media"
    [ ("type", "application/x-unknown") ]
    "a message of a type Xynolog does not know"
    (say (message ~format:"application/x-unknown" "Unknown") "?\n");
  List.iter
    (fun format ->
      let what = Printf.sprintf "a message whose format is %S" format in
      let reply = unrecorded w what (say (message ~format "Asked") "one\n") in
      Check.equal (what ^ ": its status") (`Int 400) (`Int reply.status);
      Check.contains_text what "format"
        (A.string_member "error" (json_of what reply)))
    carried_by_no_header;
  List.iter
    (fun (what, send) ->
      Check.equal what (`Int 400) (`Int (unrecorded w what send).Call.status))
    [
      ("a message with no name", say [ ("format", "text/markdown") ] "one\n");
      ( "a message after what is no turn's id",
        say (message ~prior:"a/b" "Asked") "one\n" );
      ("a turn whose id is not one", say ~turn:"q.1" (message "Asked") "one\n");
      ( "a conversation whose id has a capital",
        say ~conversation:("C-" ^ c) (message "Asked") "one\n" );
      ( "a conversation whose id is a name Windows keeps for itself",
        say ~conversation:"con" (message "Asked") "one\n" );
      ( "an instrument that is empty",
        say (message ~instrument:(`List []) "Asked") "one\n" );
    ];
  upload_refused w "given-unattributed" [] "a text of nobody's" (fun () ->
      A.give w "instructions" "nobody's\n");
  let give made_as text () = A.give w ~principal:did made_as text in
  upload_refused w "given-no-text" [] "an empty text" (give "instructions" "");
  upload_refused w "given-no-text" [] "a text that is not UTF-8"
    (give "instructions" "\xff\xfe");
  upload_refused w "given-not-json" [] "tools that are not JSON"
    (give "tool-definitions" "[{]");
  Check.equal "a text made as a message" (`Int 400)
    (`Int
       (unrecorded w "a text made as a message" (give "message" "said\n"))
         .status);
  ignore (given w "instructions" "[\"either\"]" : string);
  upload_refused w "given-made-otherwise"
    [ ("madeAs", "instructions") ]
    "a text held as the other kind"
    (give "tool-definitions" "[ \"either\" ]")

(* ── What is sent again ─────────────────────────────────────────────── *)

(* Each command again, as it was and said to be done otherwise, once more has
   been recorded since; then under the same id by another, and with other
   members. *)
let commands_again w =
  let client = A.person w "ada" and bea = A.person w "bea" in
  let c = fresh () in
  let document name =
    A.created w client.did (fields name ("file://docs/" ^ name)) (name ^ "\n")
  in
  let asked = document "asked.md" and other = document "other.md" in
  let text = given w "instructions" instructions in
  let sent =
    [
      (add_turn, turn c "q" asked);
      (start_run, start ~given:[ text ] c "r");
      (call_tools, calls ~said:"Looking." c "r" [ call "k"; call "k2" ]);
      (return_tool, result c "r" "k");
      (end_run, finish ~reason:"The model stopped." c "r");
    ]
  in
  List.iter (fun (command, payload) -> does client command payload) sent;
  List.iter
    (fun (command, payload) ->
      unrecorded w (command ^ " again") (fun () ->
          does client command payload;
          does client command (said_with (made_with "A later app") payload)))
    sent;
  Check.equal "the conversation's events"
    (`Int (List.length sent))
    (`Int (List.length (events w c)));
  let taken kind id = ("id-taken", [ ("kind", kind); ("id", id) ]) in
  List.iter2
    (fun (command, payload) (name, fill) ->
      refuses w bea command name fill (command ^ " again, by another") payload)
    sent
    [
      taken "turn" "q";
      taken "run" "r";
      taken "call" "k";
      taken "call" "k";
      ("run-over", [ ("runId", "r") ]);
    ];
  List.iter
    (fun (command, (name, fill), payload) ->
      refuses w client command name fill (command ^ ", changed") payload)
    [
      (add_turn, taken "turn" "q", turn c "q" other);
      (start_run, taken "run" "r", start c "r");
      (call_tools, taken "call" "k", calls c "r" [ call "k"; call "k2" ]);
      (call_tools, taken "call" "k2", calls c "r" [ call "k3"; call "k2" ]);
      (return_tool, taken "call" "k", result ~told:"Found two." c "r" "k");
      (end_run, ("run-over", [ ("runId", "r") ]), finish c "r");
    ]

let named w =
  let client = A.person w "ada" and c = fresh () in
  let title () = Check.at (conversation w c) [ "title" ] in
  ignore (said w c "q" (message "The first message") "one\n" : string);
  lacks "a conversation given no name" (conversation w c) [ "name" ];
  Check.equal "its title" (str "The first message") (title ());
  does client name_it (called c "Letters");
  unrecorded w "the name it has" (fun () ->
      does (A.person w "bea") name_it (called c "Letters"));
  does client name_it (called c "Bea's letters");
  Check.equal "its title, named" (str "Bea's letters") (title ());
  Check.equal "the names recorded"
    (`List [ called c "Letters"; called c "Bea's letters" ])
    (payloads (List.filter (of_type "mark:conversation-named") (events w c)))

let message_again w =
  let c = fresh () and bea = World.person_did w.A.world "bea" in
  let did = ada w in
  let first = message ~instrument:(made_with "A pen") "Asked" in
  let content = "asked once\n" in
  let id = said w c "q" first content in
  ignore (said w c "next" (message ~prior:"q" "Next") "next\n" : string);
  let again fields () =
    Check.equal "the message sent again" (str id)
      (str (said w c "q" fields content))
  in
  unrecorded w "the message sent again" (again first);
  unrecorded w "the message sent again, said to be written otherwise"
    (again (message "Asked"));
  let place = A.message_place w ~conversation:c id in
  let refuses_each () =
    List.iter
      (fun (what, principal, fields, content) ->
        upload_refused w "message-another"
          [ ("turnId", "q") ]
          what
          (fun () -> A.say w ~principal c "q" fields content))
      [
        ("another's message under its ids", bea, first, content);
        ("other words", did, first, "asked twice\n");
        ("another name", did, message "Said", content);
        ("another type", did, message ~format:"text/plain" "Asked", content);
        ("another prior turn", did, message ~prior:"next" "Asked", content);
      ]
  in
  refuses_each ();
  (* Changed by hand: a refused upload leaves the file alone, and the one that
     is accepted puts it right. *)
  A.write w place "changed by hand\n";
  refuses_each ();
  again first ();
  Check.equal "the file put right" (str content)
    (str (A.read_file (A.content_path w place)));
  let text = given w "instructions" "Be brief.\n" in
  let kept = A.given_place w (A.sha256 "Be brief.\n") in
  A.write w kept "changed by hand\n";
  Check.equal "the text sent again" (str text)
    (str (given w "instructions" "Be brief.\n"));
  Check.equal "its file put right" (str "Be brief.\n")
    (str (A.read_file (A.content_path w kept)));
  Check.equal "its events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource text)))

(* What is at the place of a file no record names yet: a crash left it there,
   or a hand did. *)
let over_what_is_there w =
  List.iter
    (fun (what, left) ->
      let c = fresh () in
      let content = "Said over " ^ what ^ ", in " ^ c ^ "\n" in
      let left = Option.value ~default:content left in
      let stored_at place send =
        A.write w place left;
        let id = send () in
        Check.equal
          ("the file stored over " ^ what)
          (str content)
          (str (A.read_file (A.content_path w place)));
        Check.equal
          ("the events of the one stored over " ^ what)
          (`List [ str "yield:created" ])
          (types_of (A.stored w (Resource id)));
        id
      in
      let id =
        String.sub (A.sha256 (Yojson.Safe.to_string (strs [ c; "q" ]))) 0 32
      in
      let said =
        stored_at (A.message_place w ~conversation:c id) (fun () ->
            said w c "q" (message "Asked") content)
      in
      Check.equal "the message" (str id) (str said);
      ignore
        (stored_at
           (A.given_place w (A.sha256 content))
           (fun () -> given w "instructions" content)
          : string))
    [
      ("an empty file", Some "");
      ("a file cut short", Some "Said");
      ("another file", Some "changed by hand\n");
      ("the same file", None);
    ]

let at_once w =
  let c = fresh () in
  let send () = said w c "q" (message "At once") "at once\n" in
  let one, two = Eio.Fiber.pair send send in
  Check.equal "the two answers" (str one) (str two);
  Check.equal "the conversation's events"
    (`List [ str "yield:turn-added" ])
    (types_of (events w c));
  Check.equal "the message's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource one)))

(* The conversations asked for by id, of the list. *)
let listed (client : A.client) ids =
  A.ask client "browse:conversations-requested"
    (`Assoc [ ("conversationIds", strs ids) ])

let resources (client : A.client) made_for_conversation =
  List.map
    (fun r -> Check.at r [ "@id" ])
    (Check.list
       (A.ask client "browse:resources-requested"
          (`Assoc
             [
               ("madeForConversation", `Bool made_for_conversation);
               ("limit", `Int 1000);
             ]))
       [ "resources" ])

(* A crash between a message's record and its turn's. *)
let cut_short w =
  let client = A.person w "ada" and c = fresh () in
  let id = said w c "q" (message "Cut short") "cut short\n" in
  A.restart w ~change:(fun document ->
      let dir = A.stream_dir w (Conversation c) in
      List.iter
        (fun (name, _) ->
          if name = A.first_event_file () then Sys.remove (dir // name))
        (A.files_under dir);
      document);
  Check.equal "a message with no turn" (str "message")
    (Check.at (descriptor w id) [ "madeAs" ]);
  holds_http_error "its conversation" "conversation-read-not-found" []
    (A.conversation w c);
  Check.equal "the list" (`List [])
    (Check.at (listed client [ c ]) [ "conversations" ]);
  Check.that "it is in no list of documents"
    (not (List.mem (str id) (resources client false)));
  upload_refused w "message-another"
    [ ("turnId", "q") ]
    "other words for it"
    (fun () -> A.say w ~principal:client.did c "q" (message "Cut short") "x\n");
  Check.equal "it sent again" (str id)
    (str (said w c "q" (message "Cut short") "cut short\n"));
  Check.equal "its events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)));
  Check.equal "the conversation's events"
    (`List [ str "yield:turn-added" ])
    (types_of (events w c))

(* ── What is answered ───────────────────────────────────────────────── *)

let agent_is sub w = `Assoc [ ("@id", str (World.person_did w.A.world sub)) ]

let what_is_read w =
  let c, q, given, a, question, answer, arguments, _, model = exchange w in
  let client = A.person w "ada" in
  does client start_run (start ~answers:"a" ~from:"q" ~calls_from:"q" c "r2");
  does client end_run (finish ~outcome:"stopped" ~reason:"Asked to." c "r2");
  does client start_run (start ~answers:"a" ~from:"a" c "r3");
  let read () = (conversation w c, run_of w c "r", listed client [ c ]) in
  let ((whole, run, list) as before) = read () in
  Check.like "the turns"
    (`List
       [
         `Assoc
           [
             ("turnId", str "q");
             ("message", at_checksum q question);
             ("by", agent_is "ada" w);
           ];
         `Assoc
           [
             ("turnId", str "a");
             ("priorTurnId", str "q");
             ("runId", str "r");
             ("message", at_checksum a answer);
             ("instrument", model);
           ];
       ])
    (Check.at whole [ "turns" ]);
  Check.like "the runs"
    (`List
       [
         `Assoc [ ("runId", str "r"); ("state", str "answered") ];
         `Assoc
           [
             ("runId", str "r2");
             ("state", str "stopped");
             ("reason", str "Asked to.");
             ("callsShownFromTurnId", str "q");
           ];
         `Assoc [ ("runId", str "r3"); ("state", str "open") ];
       ])
    (Check.at whole [ "runs" ]);
  lacks "an open run" (List.nth (Check.list whole [ "runs" ]) 2) [ "ended" ];
  Check.like "the run"
    (`Assoc
       [
         ("conversationId", str c);
         ( "run",
           `Assoc
             [
               ("runId", str "r");
               ("answersTurnId", str "q");
               ("given", `List [ at_checksum given instructions ]);
               ("shownFromTurnId", str "q");
               ("by", agent_is "ada" w);
               ("state", str "answered");
               ("instrument", model);
             ] );
         ( "steps",
           `List
             [
               `Assoc
                 [
                   ("said", str "I will look.");
                   ("by", agent_is "ada" w);
                   ("instrument", model);
                   ( "calls",
                     `List
                       [
                         `Assoc
                           [
                             ("callId", str "k");
                             ("tool", str "browse_resource");
                             ("arguments", `Assoc arguments);
                             ( "result",
                               `Assoc
                                 [
                                   ("outcome", str "returned");
                                   ("told", str "Found one.");
                                 ] );
                           ];
                       ] );
                 ];
             ] );
       ])
    run;
  let stored = events w c in
  let time n = Check.at (List.nth stored n) [ "timestamp" ] in
  Check.like "the conversation, listed"
    (`Assoc
       [
         ("total", `Int 1);
         ( "conversations",
           `List
             [
               `Assoc
                 [
                   ("conversationId", str c);
                   ("title", str "What did Bea");
                   ("began", time 0);
                   ("lastAddedTo", time 4);
                   ("writers", `List [ agent_is "ada" w ]);
                 ];
             ] );
       ])
    list;
  A.restart w;
  let whole', run', list' = read () in
  Check.equal "the same after a restart"
    (let whole, run, list = before in
     `List [ whole; run; list ])
    (`List [ whole'; run'; list' ])

let nothing_there w =
  let c = fresh () in
  ignore (said w c "q" (message "Asked") "asked\n" : string);
  let gone = fresh () in
  holds_http_error "a conversation that is not there"
    "conversation-read-not-found" [] (A.conversation w gone);
  holds_http_error "what is no conversation's id" "conversation-read-not-found"
    [] (A.conversation w "a.b");
  (* Where the file system ignores case, its folder is the conversation's. *)
  let capitals = String.uppercase_ascii c in
  holds_http_error "the conversation's id in capitals"
    "conversation-read-not-found" []
    (A.conversation w capitals);
  holds_http_error "a run of it" "run-read-no-conversation" []
    (A.run w capitals "r");
  holds_http_error "a run of a conversation that is not there"
    "run-read-no-conversation" [] (A.run w gone "r");
  holds_http_error "a run that is not there" "run-read-not-found" []
    (A.run w c "r")

let without_messages w =
  let client = A.person w "ada" and c = fresh () in
  let document =
    A.created w client.did (fields "A document" "file://docs/listed.md") "d\n"
  in
  let id = said w c "q" (message "Asked") "asked\n" in
  let text = given w "instructions" instructions in
  let page made_for_conversation =
    A.ask client "browse:resources-requested"
      (`Assoc
         [
           ("madeForConversation", `Bool made_for_conversation);
           ("limit", `Int 1);
         ])
  in
  List.iter
    (fun (made_for_conversation, inside, outside) ->
      let all = resources client made_for_conversation in
      List.iter
        (fun id -> Check.that (id ^ " is listed") (List.mem (str id) all))
        inside;
      List.iter
        (fun id ->
          Check.that (id ^ " is left out") (not (List.mem (str id) all)))
        outside;
      Check.equal "the total of a page of one"
        (`Int (List.length all))
        (Check.at (page made_for_conversation) [ "total" ]))
    [ (false, [ document ], [ id; text ]); (true, [ id; text ], [ document ]) ]

(* A knowledge base of its own, so that its list is these alone. *)
let listed_in_pages w =
  let client = A.person w "ada" in
  let say ?(did = client.did) id turn name =
    ignore (said w ~did id turn (message ?prior:None name) (name ^ "\n"))
  in
  say "c1" "t1" "First";
  say "c2" "t1" "Second";
  say "c3" "t1" "Third";
  say "c1" "t2" "First, again" ~did:(World.person_did w.A.world "bea");
  (* Neither moves a conversation. *)
  does client name_it (called "c2" "The second");
  does client start_run (start ~answers:"t1" ~from:"t1" "c2" "r");
  let page members =
    let answer =
      A.ask client "browse:conversations-requested" (`Assoc members)
    in
    `Assoc
      [
        ( "listed",
          `List
            (List.map
               (fun c -> Check.at c [ "title" ])
               (Check.list answer [ "conversations" ])) );
        ("total", Check.at answer [ "total" ]);
      ]
  in
  let is titles = `Assoc [ ("listed", strs titles); ("total", `Int 3) ] in
  Check.equal "the latest first"
    (is [ "First"; "Third"; "The second" ])
    (page []);
  Check.equal "a page" (is [ "Third" ])
    (page [ ("offset", `Int 1); ("limit", `Int 1) ]);
  Check.equal "past the end" (is []) (page [ ("offset", `Int 3) ]);
  Check.like "who has written"
    (`List [ agent_is "ada" w; agent_is "bea" w ])
    (Check.at
       (List.hd (Check.list (listed client [ "c1" ]) [ "conversations" ]))
       [ "writers" ])

(* ── The stream ─────────────────────────────────────────────────────── *)

let followed w =
  let c, _, _, _, _, _, _, _, _ = exchange w in
  let stream = A.Conversation c in
  Check.equal "where it stands, listed" (`Int 5)
    (`Int (List.assoc stream (A.streams w)));
  let stored = A.stored w stream in
  let events, last = stream_page w stream 1 in
  Check.equal "read by position" (`List stored) (`List events);
  Check.equal "its last" (`Int 5) (`Int last);
  let events, _ = stream_page w stream 4 in
  Check.equal "from the fourth"
    (`List (List.filteri (fun at _ -> at >= 3) stored))
    (`List events);
  Check.equal "of a conversation that is not there" (`Int 0)
    (`Int (snd (stream_page w (Conversation (fresh ())) 1)))

(* Each event is published once, on no scope. *)
let published w =
  let watcher = A.sidecar w "watcher" in
  let c, _, _, _, _, _, _, _, _ = exchange w in
  let stored = events w c in
  let of_it event =
    Protocol.at event [ "payload"; "conversationId" ] = Some (str c)
  in
  ignore
    (A.fact watcher "yield:turn-added" ~matches:(fun e ->
         of_it e && Check.at e [ "payload"; "turnId" ] = str "a")
      : Yojson.Safe.t);
  Check.equal "the facts" (`List stored)
    (`List (List.filter of_it (A.facts watcher)))

let staged w =
  let c, q, _, a, _, _, _, _, _ = exchange w in
  let path uri = A.in_tree w (A.content_path w uri) in
  List.iter (A.until_indexed w)
    [
      A.in_tree w (A.stream_dir w (Conversation c) // A.first_event_file ());
      path (A.message_place w ~conversation:c q);
      path (A.message_place w ~conversation:c a);
      path (A.given_place w (A.sha256 instructions));
    ]

let tests implementations =
  with_archivist implementations "conversations"
    [
      case
        "a question, a tool call and the answer are recorded as they happen, \
         and each text is a resource at its place"
        recorded_as_it_happens;
      case "a message's id and a given text's are what the table says"
        as_the_table_says;
      case
        "a turn may have several after it, and a conversation several \
         beginnings"
        branches;
      case "a turn may be a resource that was there already" already_there;
      case
        "one text given to a model in two conversations by two people is one \
         resource"
        given_once;
      case "a turn that does not follow is refused, and nothing is recorded"
        turns_refused;
      case "an answer may come further on than next after its question"
        answer_further_on;
      case
        "a run and its calls are held to the conversation, and a refused one \
         records nothing"
        runs_refused;
      case "only a turn begins a conversation" not_begun;
      case
        "a message and a given text take no new content, and a message is \
         archived as any resource is"
        content_fixed;
      case "no upload, command or copy says what a resource was made as"
        made_as_unclaimed;
      case
        "an upload that is not what it must be is refused, and nothing is \
         stored"
        uploads_refused;
      case
        "a command sent again is recorded once, and another under its id is \
         refused"
        commands_again;
      case "a name is recorded when it is new, and is the title" named;
      case
        "a message sent again is recorded once and its file put right, and \
         another under its ids is refused and leaves the file alone"
        message_again;
      case "a message and a given text are stored whatever is at their places"
        over_what_is_there;
      case "a message sent twice at once is one turn" at_once;
      case
        "a message whose turn was not recorded is in no list, and is finished \
         by being sent again"
        cut_short;
      case
        "a conversation, a run and the list say what the log adds up to, \
         before a restart and after it"
        what_is_read;
      case "what is not there is not found" nothing_there;
      case
        "the resources are listed without those made for conversations, or \
         those alone"
        without_messages;
      case "its stream is listed, and read by position" followed;
      case "each of its events is published once" published;
      case "its log, its messages and the texts given are staged" staged;
    ]
  @ with_archivist implementations "a list of conversations"
      [ case "is in pages, the one with the latest turn first" listed_in_pages ]
