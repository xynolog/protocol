(* The commands about a kind of stream, and why each may be refused, as
   Protocol's tables have them. *)

module R = Tables.Bus_registry
module M = Tables.Archivist_messages

(* The member of a payload that says which stream of [kind] it is of: none
   where a knowledge base has one stream of the kind. *)
let named_by (registry : R.t) kind =
  List.find_map
    (function
      | R.Stored_event { stream = { named_by = Some pointer; _ } as stream; _ }
        when stream.kind = kind ->
          Some (List.hd (List.rev (String.split_on_char '/' pointer)))
      | _ -> None)
    registry.channels

(* Whether what the component [name] is always has [member]. *)
let requires ~schema_at name member =
  match
    schema_at
      { Validate.file = Places.components ^ name ^ ".json"; pointer = "" }
  with
  | Some (Schema.Schema { required = Some required; _ }) ->
      List.mem member required
  | _ -> false

(* Each command about one stream of [kind], by its channel, with the component
   its payload is: a channel that changes the knowledge base, whose payload
   always says which stream of the kind it is of. *)
let about ~schema_at (registry : R.t) kind =
  match named_by registry kind with
  | None -> []
  | Some member ->
      List.filter_map
        (function
          | R.Schema { channel; schema; _ }
            when List.mem channel registry.effect_.writes
                 && requires ~schema_at schema member ->
              Some (channel, schema)
          | _ -> None)
        registry.channels

(* Each refusal of any of [commands]. *)
let refusals (messages : M.t) commands =
  List.filter
    (fun (refusal : M.refusals_item) ->
      List.exists
        (fun (channel, _) -> List.mem channel refusal.operations)
        commands)
    messages.refusals

(* What fills the message of [refusal], by name, but for the operation it is
   of. *)
let filled (refusal : M.refusals_item) =
  List.filter (( <> ) "channel") (Path_template.holes refusal.message)
