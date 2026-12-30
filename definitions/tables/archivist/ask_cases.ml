open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_ask_cases
module E = Example_cases
module Rules = Event_rule_cases

let str = E.str
let strs = E.strs
let ada = E.ada
let bea = E.bea
let optional = Rules.optional
let act = Rules.act
let optional_str name value = optional name (Option.map str value)

(* ── The resources that are there ────────────────────────────────────── *)

let made_as word = [ ("madeAs", str word) ]

(* Each by its id: the letter its content now is known by, and its stream. *)
let resources_there =
  [
    ("note", ('n', [ Rules.created "A note" 'n' "notes/note.md" ]));
    ( "rewritten",
      ( 'w',
        [
          Rules.created "A note, rewritten" 'v' "notes/rewritten.md";
          Rules.updated 'w';
        ] ) );
    ( "message",
      ( 'm',
        [
          Rules.created "A message" 'm' "notes/message.md"
            ~more:(made_as "message");
        ] ) );
    ( "instructions",
      ( 'i',
        [
          Rules.created "Instructions" 'i' "notes/instructions.md"
            ~more:(made_as "instructions");
        ] ) );
    ( "tools",
      ( 't',
        [
          Rules.created "Tools" 't' "notes/tools.md"
            ~more:(made_as "tool-definitions");
        ] ) );
  ]

(* One that has a file, and no display. *)
let with_no_display =
  ("no-display", [ Rules.added (Rules.source 's' "notes/source.txt") ])

(* The resource [id], at the checksum it now has. *)
let at_checksum ?letter id : Yojson.Safe.t =
  let letter =
    match letter with
    | Some letter -> letter
    | None -> fst (List.assoc id resources_there)
  in
  `Assoc [ ("resourceId", str id); ("contentChecksum", Rules.checksum letter) ]

(* ── What a conversation has ─────────────────────────────────────────── *)

let turn ?by ?made_with ?after ?run ?(of_ = at_checksum "note") id =
  act ?by ?made_with "yield:turn-added"
    ([ ("turnId", str id) ]
    @ optional_str "priorTurnId" after
    @ [ ("message", of_) ]
    @ optional_str "runId" run)

let named name = act "mark:conversation-named" [ ("name", str name) ]

let run ?by ?made_with ?(answers = "q") ?(given = []) ?from ?calls_from id =
  act ?by ?made_with "conversation:run-started"
    ([
       ("runId", str id);
       ("answersTurnId", str answers);
       ("given", `List given);
       ("shownFromTurnId", str (Option.value from ~default:answers));
     ]
    @ optional_str "callsShownFromTurnId" calls_from)

let call id : Yojson.Safe.t =
  `Assoc
    [
      ("callId", str id);
      ("tool", str "browse_resources");
      ("arguments", `Assoc [ ("limit", `Int 5) ]);
    ]

let call_members ?said run calls =
  [ ("runId", str run) ]
  @ optional_str "said" said
  @ [ ("calls", `List (List.map call calls)) ]

let called ?said run calls =
  act "conversation:tools-called" (call_members ?said run calls)

let result_members ?(outcome = "returned") ?(told = "Found one.") run call =
  [
    ("runId", str run);
    ("callId", str call);
    ("outcome", str outcome);
    ("told", str told);
  ]

let returned ?by run call =
  act ?by "conversation:tool-returned" (result_members run call)

let end_members ?reason ?(outcome = "failed") run =
  [ ("runId", str run); ("outcome", str outcome) ]
  @ optional_str "reason" reason

let ended ?by ?reason ?outcome run =
  act ?by "conversation:run-ended" (end_members ?reason ?outcome run)

(* ── What is asked ───────────────────────────────────────────────────── *)

let add_turn ?by ?made_with ?after ?run ?(of_ = "note") id =
  act ?by ?made_with "yield:add-turn"
    ([ ("turnId", str id) ]
    @ optional_str "priorTurnId" after
    @ [ ("resourceId", str of_) ]
    @ optional_str "runId" run)

let name_it ?by ?made_with name =
  act ?by ?made_with "mark:name-conversation" [ ("name", str name) ]

let start_run ?by ?made_with ?(answers = "q") ?(given = []) ?from ?calls_from id
    =
  act ?by ?made_with "conversation:start-run"
    ([
       ("runId", str id);
       ("answersTurnId", str answers);
       ("givenResourceIds", strs given);
       ("shownFromTurnId", str (Option.value from ~default:answers));
     ]
    @ optional_str "callsShownFromTurnId" calls_from)

let call_tools ?by ?made_with ?said run calls =
  act ?by ?made_with "conversation:call-tools" (call_members ?said run calls)

let return_tool ?by ?made_with ?outcome ?told run call =
  act ?by ?made_with "conversation:return-tool"
    (result_members ?outcome ?told run call)

let end_run ?by ?made_with ?reason ?outcome run =
  act ?by ?made_with "conversation:end-run" (end_members ?reason ?outcome run)

(* ── The cases ───────────────────────────────────────────────────────── *)

(* The case number [case]: what comes of [asked] in the conversation [id],
   whose events are [acts]. [comes_to] is given that conversation's id. *)
let case id why acts (asked : Rules.act) comes_to case =
  let of_it payload = ("conversationId", str id) :: payload in
  {
    why;
    events =
      List.mapi
        (fun i act -> Rules.recorded ~case (Of_conversation id) (i + 1) act)
        acts;
    asked =
      {
        operation = asked.type_;
        user_id = asked.by;
        payload =
          `Assoc (of_it asked.payload @ optional "instrument" asked.made_with);
      };
    comes_to =
      (match comes_to with
      | `Recorded acts ->
          Recorded
            {
              recorded =
                List.map
                  (fun (act : Rules.act) ->
                    {
                      type_ = act.type_;
                      user_id = act.by;
                      instrument = act.made_with;
                      payload = `Assoc (of_it act.payload);
                    })
                  acts;
            }
      | `Refused (refusal, filled) -> Refused { refusal; filled });
  }

let records id why acts asked act = case id why acts asked (`Recorded [ act ])
let nothing_more id why acts asked = case id why acts asked (`Recorded [])

let refuses id why acts asked refusal filled =
  case id why acts asked (`Refused (refusal, filled))

let q = turn "q"
let r = run "r"
let given = [ "tools"; "instructions" ]
let given_texts = List.map at_checksum given
let why_failed = "the model was unavailable"

let that_are_recorded =
  [
    records "begins"
      "a turn begins a conversation, and its message has the checksum that the \
       resource has now"
      []
      (add_turn "q" ~of_:"rewritten" ~made_with:E.pencil)
      (turn "q" ~of_:(at_checksum "rewritten") ~made_with:E.pencil);
    records "follows" "a turn comes after another, whoever sent that one" [ q ]
      (add_turn "b" ~by:bea ~after:"q")
      (turn "b" ~by:bea ~after:"q");
    records "answers" "a turn is the answer of an open run" [ q; r ]
      (add_turn "a" ~after:"q" ~run:"r" ~made_with:E.model)
      (turn "a" ~after:"q" ~run:"r" ~made_with:E.model);
    records "answers-further-on"
      "an answer may come further on than next after the turn that its run \
       answers"
      [ q; r; turn "meanwhile" ~after:"q" ]
      (add_turn "a" ~after:"meanwhile" ~run:"r")
      (turn "a" ~after:"meanwhile" ~run:"r");
    records "is-named" "a conversation is given a name" [ q ]
      (name_it "Letters") (named "Letters");
    records "is-named-as-before"
      "a name it had before the one it has is recorded once more"
      [ q; named "Letters"; named "Notes" ]
      (name_it "Letters") (named "Letters");
    records "starts"
      "a run is recorded with each text it is given, in the command's order, \
       and may be shown from turns on the way back from the one it answers"
      [ q; turn "a" ~after:"q"; turn "q2" ~after:"a" ]
      (start_run "r" ~answers:"q2" ~from:"q" ~calls_from:"a" ~given
         ~made_with:E.model)
      (run "r" ~answers:"q2" ~from:"q" ~calls_from:"a" ~given:given_texts
         ~made_with:E.model);
    records "starts-beside" "another run answers the turn that one answers"
      [ q; r ] (start_run "r2") (run "r2");
    records "calls" "an open run makes more calls"
      [ q; r; called "r" [ "k" ] ]
      (call_tools "r" [ "k2"; "k3" ] ~said:"I will look.")
      (called "r" [ "k2"; "k3" ] ~said:"I will look.");
    records "returns" "a call has a result, while another of its run has one"
      [ q; r; called "r" [ "k"; "k2" ]; returned "r" "k" ]
      (return_tool "r" "k2") (returned "r" "k2");
    records "ends" "a run ends without an answer" [ q; r ]
      (end_run "r" ~reason:why_failed)
      (ended "r" ~reason:why_failed);
  ]

let later = E.made_with "A later application"

let that_are_sent_again =
  [
    nothing_more "turn-sent-again"
      "a turn sent again is recorded once, though its message has other \
       content since, and it is sent with another application"
      [
        turn "q" ~of_:(at_checksum "rewritten" ~letter:'v') ~made_with:E.pencil;
        turn "b" ~after:"q";
      ]
      (add_turn "q" ~of_:"rewritten" ~made_with:later);
    nothing_more "name-sent-again"
      "a name that the conversation has is not recorded again, whoever sends it"
      [ q; named "Letters" ]
      (name_it "Letters" ~by:bea);
    nothing_more "run-sent-again"
      "a run sent again is recorded once, though it has ended since"
      [
        q;
        turn "a" ~after:"q";
        run "r" ~answers:"a" ~from:"q" ~calls_from:"q" ~given:given_texts;
        ended "r";
      ]
      (start_run "r" ~answers:"a" ~from:"q" ~calls_from:"q" ~given
         ~made_with:later);
    nothing_more "calls-sent-again"
      "calls sent again are recorded once, though their run is over"
      [ q; r; called "r" [ "k"; "k2" ] ~said:"I will look."; ended "r" ]
      (call_tools "r" [ "k"; "k2" ] ~said:"I will look." ~made_with:later);
    nothing_more "result-sent-again"
      "a result sent again is recorded once, though its run is over"
      [ q; r; called "r" [ "k" ]; returned "r" "k"; ended "r" ]
      (return_tool "r" "k" ~made_with:later);
    nothing_more "end-sent-again" "an end sent again is recorded once"
      [ q; r; ended "r" ~reason:why_failed ]
      (end_run "r" ~reason:why_failed ~made_with:later);
  ]

let not_begun id command =
  refuses id "only a turn begins a conversation" [] command
    "conversation-not-found" []

let of_no_run id ?(acts = [ q ]) command =
  refuses id "a run that is not there" acts command "run-not-found"
    [ ("runId", "gone") ]

let of_no_turn id why ?(acts = [ q ]) command =
  refuses id why acts command "turn-not-found" [ ("turnId", "gone") ]

let taken id why acts command kind its =
  refuses id why acts command "id-taken" [ ("kind", kind); ("id", its) ]

let over id why acts command =
  refuses id why acts command "run-over" [ ("runId", "r") ]

let no_given_text id why ?(given = []) resource =
  refuses id why [ q ]
    (start_run "r" ~given:(given @ [ resource; "gone-too" ]))
    "not-a-given-text"
    [ ("resourceId", resource) ]

let that_are_refused =
  let answered = [ q; r; turn "a" ~after:"q" ~run:"r" ] in
  let two_beginnings = [ q; turn "other" ] in
  [
    not_begun "name-of-none" (name_it "Too soon");
    not_begun "run-of-none" (start_run "r");
    not_begun "calls-of-none" (call_tools "r" [ "k" ]);
    not_begun "result-of-none" (return_tool "r" "k");
    not_begun "end-of-none" (end_run "r");
    of_no_run "answer-of-no-run" (add_turn "a" ~after:"q" ~run:"gone");
    of_no_run "calls-of-no-run" (call_tools "gone" [ "k" ]);
    of_no_run "result-of-no-run" (return_tool "gone" "k");
    of_no_run "end-of-no-run" (end_run "gone");
    of_no_turn "after-no-turn" "a turn after one that is not there"
      (add_turn "b" ~after:"gone");
    refuses "after-a-turn-elsewhere"
      "a turn after one that other conversations have, and this one, which has \
       none, does not"
      [] (add_turn "b" ~after:"q") "turn-not-found"
      [ ("turnId", "q") ];
    of_no_turn "run-of-no-turn" "a run that answers a turn that is not there"
      (start_run "r" ~answers:"gone" ~from:"q");
    of_no_turn "shown-from-no-turn" "a run shown from a turn that is not there"
      (start_run "r" ~from:"gone");
    of_no_turn "calls-shown-from-no-turn"
      "a run shown calls from a turn that is not there"
      (start_run "r" ~calls_from:"gone");
    refuses "of-no-message" "a turn whose message is no resource" [ q ]
      (add_turn "b" ~of_:"gone") "message-not-found" [];
    refuses "of-no-display"
      "a turn whose message is a resource with a file, and no display" [ q ]
      (add_turn "b" ~of_:"no-display")
      "message-not-found" [];
    taken "turn-taken" "a turn under the id of another" [ q ]
      (add_turn "q" ~of_:"message")
      "turn" "q";
    taken "turn-by-another" "a turn that somebody else sent" [ q ]
      (add_turn "q" ~by:bea) "turn" "q";
    taken "turn-changed" "a turn sent again, but as no run's answer" answered
      (add_turn "a" ~after:"q") "turn" "a";
    taken "run-taken" "a run under the id of another" [ q; r ]
      (start_run "r" ~given) "run" "r";
    taken "run-by-another" "a run that somebody else started" [ q; r ]
      (start_run "r" ~by:bea) "run" "r";
    taken "calls-by-another" "calls that somebody else recorded"
      [ q; r; called "r" [ "k" ] ]
      (call_tools "r" [ "k" ] ~by:bea)
      "call" "k";
    taken "call-taken" "a call under the id of one that its run made before"
      [ q; r; called "r" [ "k"; "k2" ] ]
      (call_tools "r" [ "k3"; "k2"; "k" ])
      "call" "k2";
    taken "call-twice" "two calls of one id at once" [ q; r ]
      (call_tools "r" [ "k"; "k2"; "k2"; "k" ])
      "call" "k2";
    taken "result-taken" "another result of a call that has one"
      [ q; r; called "r" [ "k" ]; returned "r" "k" ]
      (return_tool "r" "k" ~told:"Found two.")
      "call" "k";
    taken "result-changed" "a result sent again with another outcome"
      [ q; r; called "r" [ "k" ]; returned "r" "k" ]
      (return_tool "r" "k" ~outcome:"failed")
      "call" "k";
    over "answer-again" "a second answer of one run" answered
      (add_turn "a2" ~after:"q" ~run:"r");
    over "calls-when-over" "a call in a run that is over" answered
      (call_tools "r" [ "k" ]);
    over "result-when-over" "a result in a run that is over"
      [ q; r; called "r" [ "k" ]; ended "r" ]
      (return_tool "r" "k");
    over "end-when-answered" "the end of a run that has its answer" answered
      (end_run "r");
    over "end-by-another" "the end of a run that somebody else ended"
      [ q; r; ended "r" ]
      (end_run "r" ~by:bea);
    over "end-changed" "an end sent again with another outcome"
      [ q; r; ended "r" ]
      (end_run "r" ~outcome:"stopped");
    refuses "answer-elsewhere"
      "an answer on another branch than the turn that its run answers"
      (two_beginnings @ [ r ])
      (add_turn "a" ~after:"other" ~run:"r")
      "answer-elsewhere"
      [ ("turnId", "q"); ("runId", "r") ];
    refuses "answer-after-none" "an answer that comes after no turn" [ q; r ]
      (add_turn "a" ~run:"r") "answer-elsewhere"
      [ ("turnId", "q"); ("runId", "r") ];
    refuses "shown-elsewhere" "a run shown from a turn of another branch"
      two_beginnings
      (start_run "r" ~from:"other")
      "shown-elsewhere"
      [ ("turnId", "other"); ("answersTurnId", "q") ];
    refuses "calls-shown-elsewhere"
      "a run shown calls from a turn after the one it answers"
      [ q; turn "a" ~after:"q" ]
      (start_run "r" ~calls_from:"a")
      "shown-elsewhere"
      [ ("turnId", "a"); ("answersTurnId", "q") ];
    no_given_text "given-no-resource" "a run given a text that is not there"
      "gone" ~given;
    no_given_text "given-a-note" "a run given a resource made as nothing" "note";
    no_given_text "given-a-message" "a run given a message" "message";
    refuses "result-of-no-call" "a result of a call that the run did not make"
      [ q; r; run "r2"; called "r2" [ "k" ] ]
      (return_tool "r" "k") "call-not-found"
      [ ("callId", "k"); ("runId", "r") ];
  ]

(* Each of these could be refused for what comes later, too. *)
let in_order =
  let first is before = Printf.sprintf "%s is found before %s" is before in
  let two_beginnings = [ q; turn "other" ] in
  [
    taken "turn-first"
      (first "an id that is taken" "a message that is not there")
      [ q ]
      (add_turn "q" ~of_:"gone" ~after:"gone")
      "turn" "q";
    refuses "message-first"
      (first "a message that is not there" "a turn that is not")
      [ q ]
      (add_turn "b" ~of_:"gone" ~after:"gone")
      "message-not-found" [];
    of_no_turn "turn-before-run"
      (first "a turn that is not there" "a run that is not")
      (add_turn "b" ~after:"gone" ~run:"gone-too");
    over "over-before-elsewhere"
      (first "a run that is over" "an answer in another place")
      [ q; r; ended "r" ]
      (add_turn "a" ~run:"r");
    taken "run-first"
      (first "an id that is taken" "a turn that is not there")
      [ q; r ]
      (start_run "r" ~answers:"gone")
      "run" "r";
    of_no_turn "answered-first"
      (first "the turn that a run answers" "those it is shown from")
      (start_run "r" ~answers:"gone" ~from:"gone-too" ~calls_from:"gone-three");
    of_no_turn "shown-first"
      (first "a turn it is shown from" "the one its calls are shown from")
      (start_run "r" ~from:"gone" ~calls_from:"gone-too");
    of_no_turn "there-before-elsewhere"
      (first "a turn that is not there" "one of another branch")
      ~acts:two_beginnings
      (start_run "r" ~from:"other" ~calls_from:"gone");
    refuses "elsewhere-before-given"
      (first "a turn of another branch" "a text that is not one to be given")
      two_beginnings
      (start_run "r" ~from:"other" ~given:[ "note" ])
      "shown-elsewhere"
      [ ("turnId", "other"); ("answersTurnId", "q") ];
    taken "call-before-over"
      (first "an id that is taken" "a run that is over")
      [ q; r; called "r" [ "k" ]; ended "r" ]
      (call_tools "r" [ "k"; "k2" ])
      "call" "k";
    taken "result-before-over"
      (first "a result that is there" "a run that is over")
      [ q; r; called "r" [ "k" ]; returned "r" "k"; ended "r" ]
      (return_tool "r" "k" ~by:bea)
      "call" "k";
    over "over-before-no-call"
      (first "a run that is over" "a call that it did not make")
      [ q; r; ended "r" ]
      (return_tool "r" "k");
  ]

let v =
  Author.table "archivist" "ask-cases" ~stamp
    {
      comment =
        "What the Archivist records of a command about a conversation, and \
         what it refuses (ARCHIVIST.md § Conversations). Each case has the \
         events of one conversation, invented and as few as can be, what is \
         `asked` and by whom, and what that comes to: each event `recorded`, \
         none where the command is recorded already, or the `refusal`, by its \
         name in definitions/tables/archivist/messages.ml, with what fills its \
         message. Where more than one refusal could be given, the one here is \
         the one that is. The conversations are in one knowledge base, that of \
         the example but for its streams, with `resources`. No case has the \
         files its events name, and each checksum is one letter over and over. \
         It is not said how what is asked reaches the Archivist.";
      resources =
        List.concat
          (List.mapi
             (fun i (id, acts) ->
               List.mapi
                 (fun j act ->
                   Rules.recorded ~case:(900 + i) (Of_resource id) (j + 1) act)
                 acts)
             (List.map (fun (id, (_, acts)) -> (id, acts)) resources_there
             @ [ with_no_display ]));
      cases =
        List.mapi
          (fun i case -> case (i + 1))
          (that_are_recorded @ that_are_sent_again @ that_are_refused @ in_order);
    }
