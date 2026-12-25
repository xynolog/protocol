(* Who may emit a channel through the gateway's /bus/emit, as
   bus/registry.json's mayEmit states it, with the two classes it derives:
   an operation's result and failure need the role mayEmit.replies names,
   unless another role lists them, and an inProcess channel is emitted by
   nobody. Every consumer asks this, so the derivation is written once. *)

module R = Tables.Bus_registry

type t = Anyone | Role of string | Nobody

let of_channel (reg : R.t) channel =
  let m = reg.may_emit in
  let reply (o : R.operations_item) =
    String.equal o.result channel || String.equal o.failure channel
  in
  if List.mem channel m.anyone then Anyone
  else if List.mem channel m.nobody then Nobody
  else
    match
      List.find_opt
        (fun (r : R.roles_item) -> List.mem channel r.channels)
        m.roles
    with
    | Some r -> Role r.role
    | None ->
        if List.exists reply reg.operations then Role m.replies
        else if List.mem channel reg.in_process.channels then Nobody
        else
          invalid_arg
            (Printf.sprintf
               "May_emit.of_channel: bus/registry.json's mayEmit names no \
                emitter for %S"
               channel)
