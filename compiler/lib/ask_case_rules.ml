(* Each case of archivist/ask-cases.json, and of archivist/lean-ask-cases.json,
   which Lean writes, is a conversation, a command about it, and what comes of
   that. Lean holds what the Archivist accepts to them (lean/).

   - `resources` are resources' streams, each whole and in its order.
   - `events` are of one conversation, that which is asked about, and no two
     cases are of one. No two events have one id. So a knowledge base can have
     what is there in every case of both tables.
   - What is asked is a command about a conversation, as its schema has it.
   - What is recorded is events of that conversation, each with the payload its
     channel's has, of whoever asks and with what they did it with.
   - A refusal is one of that command's, and what fills it is what its message
     has to be filled.
   - Each refusal of each command is some case's. *)

module Cases = Tables.Archivist_ask_cases
module Lean = Tables.Archivist_lean_ask_cases
module R = Tables.Bus_registry
module M = Tables.Archivist_messages

let file = "archivist/ask-cases.json"
let lean_file = "archivist/lean-ask-cases.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

(* Lean's cases, as those by hand are. *)
let of_lean (table : Lean.t) : Cases.cases_item list =
  let comes_to : Lean.archivist_ask_cases_comes_to -> Cases.comes_to = function
    | Recorded { recorded } ->
        Recorded
          {
            recorded =
              List.map
                (fun ({ type_; user_id; instrument; payload } :
                       Lean.archivist_ask_cases_recorded_item) :
                     Cases.recorded_item ->
                  { type_; user_id; instrument; payload })
                recorded;
          }
    | Refused { refusal; filled } -> Refused { refusal; filled }
  in
  List.map
    (fun (case : Lean.cases_item) : Cases.cases_item ->
      let { operation; user_id; payload } : Lean.archivist_ask_cases_asked =
        case.asked
      in
      {
        why = case.why;
        events = case.events;
        asked = { operation; user_id; payload };
        comes_to = comes_to case.comes_to;
      })
    table.cases

(* [events] by the streams they are in, each stream's in their order here. *)
let by_stream registry events =
  let stream = Event_case_rules.stream_of registry in
  List.map
    (fun its -> (its, List.filter (fun event -> stream event = its) events))
    (List.sort_uniq compare (List.map stream events))

let refusals ~ids ~codes ~schema_at (registry : R.t) (messages : M.t)
    (by_hand : Cases.t) (lean : Lean.t) =
  let found = ref [] in
  let add refusals = found := List.rev_append refusals !found in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> add [ { Decode.file; pointer; message } ])
      fmt
  in
  let taken = ref [] and conversations = ref [] and refused = ref [] in
  let unstreamed file pointer events =
    add
      (Event_case_rules.unstreamed ~ids ~codes ~schema_at registry ~taken file
         pointer events)
  in
  let kind = R.Conversation in
  let member = Option.get (Commands.named_by registry kind) in
  let commands = Commands.about ~schema_at registry kind in
  List.iter
    (fun (stream, events) ->
      (match stream with
      | Some (R.Resource, _) -> ()
      | _ -> refuse file "/resources" "has an event of no resource");
      unstreamed file "/resources" events)
    (by_stream registry by_hand.resources);
  let table file (cases : Cases.cases_item list) =
    List.iteri
      (fun i ({ events; asked; comes_to; _ } : Cases.cases_item) ->
        let refuse pointer = refuse file pointer in
        let pointer = "" / "cases" / string_of_int i in
        let conversation = Decode.at_pointer ("" / member) asked.payload in
        unstreamed file (pointer / "events") events;
        if
          List.exists
            (fun event ->
              Event_case_rules.stream_of registry event
              <> Some (kind, conversation))
            events
        then
          refuse (pointer / "events")
            "are not of the conversation that is asked about";
        if List.mem conversation !conversations then
          refuse
            (pointer / "asked" / "payload")
            "is about a conversation that is another case's too";
        conversations := conversation :: !conversations;
        (match List.assoc_opt asked.operation commands with
        | None ->
            refuse
              (pointer / "asked" / "operation")
              "is no command about a conversation"
        | Some component ->
            add
              (Event_case_rules.unlike ~ids ~codes ~schema_at component file
                 (pointer / "asked" / "payload")
                 asked.payload);
            if
              Decode.at_pointer ("" / registry.stamps.emitter) asked.payload
              <> None
            then
              refuse
                (pointer / "asked" / "payload")
                "says who sent it, which the gateway does");
        let pointer = pointer / "comesTo" in
        match comes_to with
        | Recorded { recorded } ->
            List.iteri
              (fun i (event : Cases.recorded_item) ->
                let pointer = pointer / "recorded" / string_of_int i in
                let whole =
                  `Assoc
                    [
                      ("type", `String event.type_); ("payload", event.payload);
                    ]
                in
                add
                  (Followed_rules.unrecorded ~ids ~codes ~schema_at registry
                     file pointer whole);
                if
                  Event_case_rules.stream_of registry whole
                  <> Some (kind, conversation)
                then
                  refuse pointer
                    "is not of the conversation that is asked about";
                if event.user_id <> asked.user_id then
                  refuse (pointer / "userId") "is not who asks";
                if
                  event.instrument
                  <> Decode.at_pointer
                       ("" / registry.instrument.field)
                       asked.payload
                then
                  refuse (pointer / "instrument") "is not what it is asked with")
              recorded
        | Refused { refusal; filled } -> (
            match
              List.find_opt
                (fun (its : M.refusals_item) ->
                  its.name = refusal && List.mem asked.operation its.operations)
                messages.refusals
            with
            | None ->
                refuse (pointer / "refusal") "is no refusal of %s"
                  asked.operation
            | Some its ->
                refused := (asked.operation, refusal) :: !refused;
                let fills = List.sort compare (Commands.filled its) in
                if List.sort compare (List.map fst filled) <> fills then
                  refuse (pointer / "filled") "is not of [%s]"
                    (String.concat "," fills)))
      cases
  in
  table file by_hand.cases;
  table lean_file (of_lean lean);
  List.iter
    (fun (refusal : M.refusals_item) ->
      List.iter
        (fun (command, _) ->
          if
            List.mem command refusal.operations
            && not (List.mem (command, refusal.name) !refused)
          then
            refuse file "/cases" "none has %s refused as %s" command
              refusal.name)
        commands)
    messages.refusals;
  List.rev !found
