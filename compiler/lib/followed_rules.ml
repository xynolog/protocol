(* What a service follows of the bus, or applies of the record, is a table of
   channels, and each agrees with the bus registry.

   - Every channel librarian/followed.json, smelter/applied.json and
     weaver/folded.json names is one bus/registry.json declares.
   - Every event smelter/applied.json and weaver/folded.json names is a
     recorded one: its channel carries a stored event, as each channel of
     PERSISTED_EVENT_TYPES does.
   - No signal librarian/followed.json names is a recorded event: a Librarian
     follows none. *)

module R = Tables.Bus_registry

type recorded = Each | None_of_them

let tables =
  [
    ("librarian/followed.json", "signals", None_of_them);
    ("smelter/applied.json", "events", Each);
    ("weaver/folded.json", "events", Each);
  ]

let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

let refusals ~(read_json : string -> Yojson.Safe.t option) (registry : R.t) =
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
  List.rev !found
