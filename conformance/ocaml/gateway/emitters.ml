(* Who may emit a channel through POST /bus/emit, as the bus registry's
   mayEmit says. An emit by a principal the channel does not admit is refused
   before its payload is read: 403 when the principal lacks the channel's
   role, 400 when no principal may emit the channel. An emit by one it admits
   is not refused for who sent it. A 403 holds no key. Semantics from
   contract/RBAC.md § Who may emit a channel. *)

open Xynolog_conformance
open Support
open Case
module May_emit = Xynolog_protocol.May_emit
module R = Xynolog_protocol.Tables.Bus_registry

(* One channel of each way the registry decides who may emit it: the first
   of each list mayEmit states, the first reply the role mayEmit.replies names
   may emit, the first that is another role's, and the first in-process
   channel. *)
let decided () =
  let registry = (Protocol.tables ()).bus_registry in
  let first what = function [] -> [] | channel :: _ -> [ (what, channel) ] in
  let of_a_service, of_another =
    List.partition
      (fun reply ->
        Protocol.may_emit reply = May_emit.Role registry.may_emit.replies)
      (List.concat_map
         (fun (o : R.operations_item) -> [ o.result; o.failure ])
         registry.operations)
  in
  first "a channel any principal may emit" registry.may_emit.anyone
  @ List.concat_map
      (fun (r : R.roles_item) ->
        first ("a channel only " ^ r.role ^ " may emit") r.channels)
      registry.may_emit.roles
  @ first "a channel nobody may emit" registry.may_emit.nobody
  @ first "a reply" of_a_service
  @ first "a reply another role sends" of_another
  @ first "an in-process channel" registry.in_process.channels

let roles () =
  List.map
    (fun (r : Xynolog_protocol.Tables.Principals_roles.roles_item) -> r.role)
    (Protocol.tables ()).principals_roles.roles

(* An emit on [channel] whose payload is empty: the emitter is decided before
   the payload is read, so a channel that admits the emitter answers 202 or
   refuses the payload. *)
let emit ?key (w : World.t) token channel =
  World.emit w ?key token
    (`Assoc [ ("channel", `String channel); ("payload", `Assoc []) ])

let error (reply : Call.reply) = `String (text_member "error" reply)

(* Not refused for who sent it: published, or refused for its payload. *)
let admitted what channel (reply : Call.reply) =
  conforms "POST" "/bus/emit" reply;
  let payload_refused =
    Protocol.message_text "invalid-payload"
      ~fill:[ ("channel", channel); ("problems", "") ]
  in
  if
    not
      (reply.status = 202
      || reply.status = 400
         && String.starts_with ~prefix:payload_refused
              (text_member "error" reply))
  then
    failwith
      (Printf.sprintf "%s: refused for who sent it: %d %s" what reply.status
         (Call.shown reply.text))

let forbidden what channel role (reply : Call.reply) =
  status what 403 reply;
  conforms "POST" "/bus/emit" reply;
  Check.equal (what ^ ": its error")
    (`String
       (Protocol.message_text "emit-forbidden"
          ~fill:[ ("channel", channel); ("role", role) ]))
    (error reply)

let not_emitted what channel (reply : Call.reply) =
  status what 400 reply;
  conforms "POST" "/bus/emit" reply;
  Check.equal (what ^ ": its error")
    (`String
       (Protocol.message_text "not-emitted" ~fill:[ ("channel", channel) ]))
    (error reply)

let decides (w : World.t) =
  let person = World.person w "emitter" in
  let unroled, _ = World.agent w ~roles:[] "holds-no-role" in
  let every, _ = World.agent w ~roles:(roles ()) "holds-every-role" in
  let holder role = fst (World.agent w ~roles:[ role ] ("holds-" ^ role)) in
  List.iter
    (fun (what, channel) ->
      let what = Printf.sprintf "%s, %s" what channel in
      match Protocol.may_emit channel with
      | May_emit.Anyone ->
          admitted (what ^ ", by a person") channel (emit w person channel)
      | Role role ->
          forbidden (what ^ ", by a person") channel role
            (emit w person channel);
          forbidden
            (what ^ ", by an agent holding no role")
            channel role (emit w unroled channel);
          admitted
            (what ^ ", by an agent holding " ^ role)
            channel
            (emit w (holder role) channel)
      | Nobody ->
          not_emitted (what ^ ", by a person") channel (emit w person channel);
          not_emitted
            (what ^ ", by an agent holding every role")
            channel (emit w every channel))
    (decided ())

(* Every channel, emitted by a service's account and by a worker's, neither of
   which holds the other's role. Each is admitted where any principal is and
   where its own role is, and refused everywhere else: a worker, an event of
   the record, a service's reply and what only the dispatcher says; a service,
   what becomes of a job and what a worker answers. *)
let by_each_account (w : World.t) =
  List.iter
    (fun (whose, roles) ->
      let token, _ = World.agent w ~roles ("only-a-" ^ whose) in
      List.iter
        (fun channel ->
          let what = Printf.sprintf "%s, by a %s" channel whose in
          let reply = emit w token channel in
          match Protocol.may_emit channel with
          | May_emit.Role role when not (List.mem role roles) ->
              forbidden what channel role reply
          | Anyone | Role _ -> admitted what channel reply
          | Nobody -> not_emitted what channel reply)
        (Protocol.tables ()).bus_registry.channel_order.event_map)
    [
      ("service", [ Protocol.service_role () ]);
      ("worker", Protocol.worker_roles ());
    ]

let not_held (w : World.t) =
  let role, channel =
    match (Protocol.tables ()).bus_registry.may_emit.roles with
    | { role; channels = channel :: _ } :: _ -> (role, channel)
    | _ ->
        failwith
          "definitions/tables/bus/registry.ml's mayEmit names no role with a \
           channel"
  in
  let key = Fresh.uuid () in
  let before, _ = World.agent w ~roles:[] "granted-later" in
  forbidden "the emit before the grant" channel role
    (emit w ~key before channel);
  let after, _ = World.agent w ~roles:[ role ] "granted-later" in
  admitted "the same emit under the same key, after the grant" channel
    (emit w ~key after channel)

let tests implementations =
  let make = plain implementations in
  World.each_plane ~make ~world:Fun.id ~close:World.close "who may emit"
    [
      case
        "an emit is refused 403 by a principal without its channel's role, and \
         400 on a channel nobody may emit, before its payload is read; a \
         principal the channel admits is not refused for who it is \
         (definitions/tables/bus/registry.ml's mayEmit)"
        decides;
      case
        "a worker is no service, and a service is no worker: of every channel, \
         an account of either may emit those any principal may and those of \
         its own role, and no other"
        by_each_account;
      case
        "a 403 holds no Idempotency-Key: once its principal holds the role, \
         the same emit under the same key is answered afresh, not refused \
         again for who sent it"
        not_held;
    ]
