(* Each case of archivist/event-rule-cases.json, and of
   archivist/lean-event-rule-cases.json, which Lean writes, is a stream, and
   what it adds up to. Lean holds what each event changes to them (lean/).

   - Each of `events` is a recorded event, with the payload its channel's has,
     numbered by its place, and all of them are of one stream. No two events
     have one id. No two cases are of one stream, but for the vocabulary's. So
     a knowledge base can have the streams of both tables.
   - `comesTo` is what a stream of its kind comes to, as its schema has it. *)

module Cases = Tables.Archivist_event_rule_cases
module Lean = Tables.Archivist_lean_event_rule_cases
module R = Tables.Bus_registry

let file = "archivist/event-rule-cases.json"
let lean_file = "archivist/lean-event-rule-cases.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

(* The stream that [event] is in: its kind, and what it is of, where a knowledge
   base has more than one of the kind. None, where it is no recorded event. *)
let stream_of (registry : R.t) event =
  List.find_map
    (function
      | R.Stored_event { event = type_; stream; _ }
        when Decode.at_pointer "/type" event = Some (`String type_) ->
          Some
            ( stream.kind,
              Option.bind stream.named_by (fun member ->
                  Decode.at_pointer member event) )
      | _ -> None)
    registry.channels

(* Lean's cases, as those by hand are. The two tables have one schema for what a
   stream comes to and a type each, so a form that it gains is one that this
   doesn't compile without. *)
let of_lean (table : Lean.t) : Cases.cases_item list =
  let comes_to : Lean.archivist_event_rule_cases_comes_to -> Cases.comes_to =
    function
    | View { view } -> View { view }
    | Vocabulary { entity_types; tag_schemas } ->
        Vocabulary { entity_types; tag_schemas }
    | Conversation { conversation; runs } -> Conversation { conversation; runs }
    | Misfit -> Misfit
  in
  List.map
    (fun (case : Lean.cases_item) : Cases.cases_item ->
      {
        why = case.why;
        events = case.events;
        comes_to = comes_to case.comes_to;
      })
    table.cases

let refusals ~ids ~codes ~schema_at (registry : R.t) (by_hand : Cases.t)
    (lean : Lean.t) =
  let found = ref [] in
  let streams = ref [] and event_ids = ref [] in
  let table file (cases : Cases.cases_item list) =
    let refuse pointer fmt =
      Printf.ksprintf
        (fun message -> found := { Decode.file; pointer; message } :: !found)
        fmt
    in
    let holds pointer name value =
      let file = Places.components ^ name ^ ".json" in
      match schema_at { Validate.file; pointer = "" } with
      | None -> refuse pointer "%s is no component" name
      | Some schema ->
          List.iter
            (fun (pointer, why) ->
              refuse pointer "is not as %s has it: %s" name why)
            (Validate.errors ids ~codes schema_at schema value pointer)
    in
    let recorded pointer i event =
      let pointer = pointer / string_of_int i in
      holds pointer "StoredEventResponse" event;
      found :=
        List.rev_append
          (Followed_rules.unrecorded ~ids ~codes ~schema_at registry file
             pointer event)
          !found;
      if
        Decode.at_pointer "/metadata/sequenceNumber" event
        <> Some (`Int (i + 1))
      then refuse pointer "is not numbered %d" (i + 1);
      let id = Decode.at_pointer "/id" event in
      if List.mem id !event_ids then
        refuse (pointer / "id") "is another event's too";
      event_ids := id :: !event_ids
    in
    let comes_to pointer (kind : R.kind) (state : Cases.comes_to) =
      match (kind, state) with
      | R.Resource, Cases.View { view } ->
          holds (pointer / "view") "ResourceView" view
      | R.Vocabulary, Cases.Vocabulary { entity_types; tag_schemas } ->
          holds (pointer / "entityTypes") "EntityTypesProjection" entity_types;
          holds (pointer / "tagSchemas") "TagSchemasProjection" tag_schemas
      | R.Conversation, Cases.Conversation { conversation; runs } ->
          holds (pointer / "conversation") "Conversation" conversation;
          List.iteri
            (fun i ->
              holds (pointer / "runs" / string_of_int i) "ConversationRunDetail")
            runs
      | R.Conversation, Cases.Misfit -> ()
      | _ ->
          refuse pointer "is not what a %s's stream comes to"
            (R.kind_value kind)
    in
    List.iteri
      (fun i (case : Cases.cases_item) ->
        let pointer = "" / "cases" / string_of_int i in
        let events = pointer / "events" in
        List.iteri (recorded events) case.events;
        match
          List.sort_uniq compare
            (List.filter_map (stream_of registry) case.events)
        with
        | [ ((kind, _) as stream) ] ->
            if kind <> R.Vocabulary && List.mem stream !streams then
              refuse events "are of a stream that is another case's too";
            streams := stream :: !streams;
            comes_to (pointer / "comesTo") kind case.comes_to
        | _ -> refuse events "are not of one stream")
      cases
  in
  table file by_hand.cases;
  table lean_file (of_lean lean);
  List.rev !found
