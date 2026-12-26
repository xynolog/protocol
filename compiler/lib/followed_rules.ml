(* What a service follows of the bus, or applies of the record, is a table of
   channels, and each agrees with the bus registry.

   - Every channel dispatcher/followed.json, librarian/followed.json,
     smelter/applied.json and weaver/folded.json names is one bus/registry.json
     declares.
   - Every event dispatcher/followed.json, smelter/applied.json and
     weaver/folded.json names is a recorded one: its channel carries a stored
     event, as each channel of PERSISTED_EVENT_TYPES does.
   - No signal librarian/followed.json names is a recorded event: a Librarian
     follows none.
   - Every event weaver/fold-cases.json gives a Weaver is a recorded one, with
     the payload its channel's has. Its other members are the table's own
     schema to hold. *)

module R = Tables.Bus_registry
module Fold = Tables.Weaver_fold_cases

type recorded = Each | None_of_them

let tables =
  [
    ("dispatcher/followed.json", "events", Each);
    ("librarian/followed.json", "signals", None_of_them);
    ("smelter/applied.json", "events", Each);
    ("weaver/folded.json", "events", Each);
  ]

let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let fold_cases = "weaver/fold-cases.json"

(* How the event at [pointer] of the fold's cases is none the record can
   hold. *)
let unrecorded ~ids ~codes ~schema_at (registry : R.t) pointer event =
  let refusal pointer message =
    { Decode.file = fold_cases; pointer; message }
  in
  let own name =
    Option.value (Decode.at_pointer ("" / name) event) ~default:`Null
  in
  match
    List.find_map
      (function
        | R.Stored_event { event = type_; payload; _ }
          when own "type" = `String type_ ->
            Some payload
        | _ -> None)
      registry.channels
  with
  | None -> [ refusal (pointer / "type") "names no recorded event" ]
  | Some component -> (
      let pointer = pointer / "payload" in
      let file = "components/schemas/" ^ component ^ ".json" in
      match schema_at { Validate.file; pointer = "" } with
      | None -> [ refusal pointer (component ^ " is no component") ]
      | Some schema ->
          List.map
            (fun (pointer, message) ->
              refusal pointer
                (Printf.sprintf "is not as %s has it: %s" component message))
            (Validate.errors ids ~codes schema_at schema (own "payload") pointer)
      )

let refusals ~ids ~schema_at ~(read_json : string -> Yojson.Safe.t option)
    (registry : R.t) (fold : Fold.t) =
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let declared = List.map Registry_rules.name registry.channels in
  let stored =
    List.filter_map
      (fun (c : R.channels_item) ->
        match c with Stored_event { channel; _ } -> Some channel | _ -> None)
      registry.channels
  in
  List.iter
    (fun (file, member, recorded) ->
      match Option.bind (read_json file) (Decode.at_pointer ("" / member)) with
      | Some (`List channels) ->
          List.iteri
            (fun i channel ->
              let pointer = "" / member / string_of_int i in
              match channel with
              | `String channel when not (List.mem channel declared) ->
                  refuse file pointer
                    "%s is no channel bus/registry.json declares" channel
              | `String channel -> (
                  match (recorded, List.mem channel stored) with
                  | Each, false ->
                      refuse file pointer
                        "%s is no recorded event: bus/registry.json's channel \
                         carries no stored event"
                        channel
                  | None_of_them, true ->
                      refuse file pointer
                        "%s is a recorded event, and a Librarian follows none"
                        channel
                  | _ -> ())
              | _ -> ())
            channels
      | _ -> refuse file "" "is missing its %s" member)
    tables;
  let codes = Codes_rules.codes ~read_json in
  let given =
    List.concat
      (List.mapi
         (fun i (case : Fold.cases_item) ->
           List.concat
             (List.mapi
                (fun j event ->
                  unrecorded ~ids ~codes ~schema_at registry
                    ("" / "cases" / string_of_int i / "history"
                   / string_of_int j)
                    event)
                case.history))
         fold.cases)
  in
  List.rev !found @ given
