(* What the Archivist accepts (ARCHIVIST.md § What is recorded, and what is
   refused): one started on the conversations of
   definitions/tables/archivist/ask_cases.ml, and of those that Lean writes
   (lean_ask_cases.ml), with the resources there, is asked what each case asks,
   and records or refuses it as the case says. *)

open Xynolog_conformance
open Support
open Case
module Cases = Xynolog_protocol.Tables.Archivist_ask_cases
module Rules = Xynolog_protocol.Ask_case_rules

(* Whoever has the DID [did]. *)
let asker w did =
  let subject = List.hd (List.rev (String.split_on_char ':' did)) in
  let client = A.person w subject in
  Check.equal "whoever asks" (str did) (str client.did);
  client

(* [event], but for what the record gives it. *)
let as_asked event =
  match event with
  | `Assoc members ->
      `Assoc
        (List.filter
           (fun (member, _) ->
             not (List.mem member [ "id"; "timestamp"; "version"; "metadata" ]))
           members)
  | _ -> event

let comes_to (given : Cases.cases_item) (w : A.t) =
  let { operation; user_id; payload } : Cases.asked = given.asked in
  let client = asker w user_id in
  match given.comes_to with
  | Refused { refusal; filled } ->
      Conversations.refuses w client operation refusal filled operation payload
  | Recorded { recorded } ->
      let id = A.string_member "conversationId" payload in
      Conversations.unrecorded ~but:(Conversation id) w "every other stream"
        (fun () -> Conversations.does client operation payload);
      let before = List.length given.events in
      let added =
        List.filteri (fun i _ -> i >= before) (Conversations.events w id)
      in
      Check.equal "what is recorded"
        (`List
           (List.map
              (fun (event : Cases.recorded_item) ->
                `Assoc
                  ([
                     ("type", str event.type_);
                     ("userId", str event.user_id);
                     ("payload", event.payload);
                   ]
                  @ Conversing.optional "instrument" event.instrument))
              recorded))
        (`List (List.map as_asked added))

let tests implementations =
  let tables = Protocol.tables () in
  let by_hand = tables.archivist_ask_cases in
  let cases = by_hand.cases @ Rules.of_lean tables.archivist_lean_ask_cases in
  let streams =
    List.map snd (Rules.by_stream tables.bus_registry by_hand.resources)
    @ List.filter (( <> ) [])
        (List.map (fun (given : Cases.cases_item) -> given.events) cases)
  in
  with_archivist implementations ~kb:Folder.kb ~git_sync:false
    ~before:(Event_rules.written streams)
    "what is recorded, and what is refused"
    (List.map
       (fun (given : Cases.cases_item) -> case given.why (comes_to given))
       cases)
