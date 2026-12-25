(* A conversation as the suites hold one, each part recorded by the Archivist:
   a turn with its message, a text a model is given, and a run. *)

module A = Archivist_world

let str s = `String s
let optional name = Option.fold ~none:[] ~some:(fun value -> [ (name, value) ])
let ids members = List.map (fun (name, id) -> (name, str id)) members

(* A command's payload about the conversation [id]. *)
let of_conversation id members = `Assoc (("conversationId", str id) :: members)

(* The fields of a message named [name]. *)
let message ?prior ?run ?instrument ?(format = "text/markdown") name =
  [ ("name", name); ("format", format) ]
  @ optional "priorTurnId" prior
  @ optional "runId" run
  @ optional "instrument" (Option.map Yojson.Safe.to_string instrument)

(* conversation:start-run's payload. *)
let start ?(given = []) ?(from = "q") ?calls_from ?(answers = "q") id run =
  of_conversation id
    (ids
       ([
          ("runId", run); ("answersTurnId", answers); ("shownFromTurnId", from);
        ]
       @ optional "callsShownFromTurnId" calls_from)
    @ [ ("givenResourceIds", `List (List.map str given)) ])

(* A message sent as [did]'s that must be recorded: its resource's id. *)
let said kb ~did id turn fields content =
  A.recorded_id (A.say kb ~principal:did id turn fields content)

(* A text a model is given, sent as [did]'s: its resource's id. *)
let given kb ~did made_as text =
  A.recorded_id (A.give kb ~principal:did made_as text)

(* A run [who] starts in the conversation [id], which must be recorded. *)
let started (who : A.client) ?given ~answers id run =
  ignore
    (A.ask who "conversation:start-run"
       (start ?given ~from:answers ~answers id run)
      : Yojson.Safe.t)

(* What the graph is to hold of the conversation [id], from its log as the
   Archivist wrote it: as definitions/tables/graph/store_cases.ml's
   `conversationRead` answers one, each set in the order of its ids. *)
let intended kb id =
  let events = A.stored kb (Conversation id) in
  let of_type type_ =
    List.filter
      (fun event -> Protocol.at event [ "type" ] = Some (str type_))
      events
  in
  let at event path = Check.at event ("payload" :: path) in
  let turns = of_type "yield:turn-added" in
  `Assoc
    [
      ("conversationId", str id);
      ("created", Check.at (List.hd turns) [ "timestamp" ]);
      ( "turns",
        `List
          (List.sort compare
             (List.map
                (fun turn ->
                  `Assoc
                    ([ ("turnId", at turn [ "turnId" ]) ]
                    @ optional "priorTurnId"
                        (Protocol.at turn [ "payload"; "priorTurnId" ])
                    @ [ ("resourceId", at turn [ "message"; "resourceId" ]) ]))
                turns)) );
      ( "given",
        `List
          (List.sort_uniq compare
             (List.concat_map
                (fun run ->
                  List.map
                    (fun text -> Check.at text [ "resourceId" ])
                    (Check.list run [ "payload"; "given" ]))
                (of_type "conversation:run-started"))) );
    ]
