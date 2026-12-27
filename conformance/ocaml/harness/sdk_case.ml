(* Runs one case against one SDK's driver (conformance/sdk/README.md, "A
   case"). The client is the driver's; the backend is the world's real
   gateway behind the client proxy, with a participant the suite plays in
   place of the services and of a worker.

   Beyond its steps, every case holds the client to four things it never
   has to state: each request it sent is one the spec declares, with a body
   the spec accepts; it sent nothing the case did not account for; the
   frames it delivered on a channel are exactly the events the gateway sent
   it there, once each and in order; and every failure it reported carries a
   code from definitions/tables/errors/codes.ml.

   The layers account for the wire differently. A wire case reads it as a
   transcript: every request, in order, as a worker case reads a worker's
   (conformance/worker/README.md). A live case reads what the live contract
   means on it: each request the client makes of a service (a fetch), in
   order and none unaccounted, and the scopes its stream has come to name.
   How many times it reopened the stream to get there is the wire layer's to
   judge. *)

open Xynolog_protocol
module Conformance = Tables.Conformance_case

(* How long a step waits for what it expects. Never compared: a conforming
   client is not timed, only waited for. *)
let wait = 15.0

(* How much sooner than a stated Retry-After a client may return and still
   have waited it: the two ends read different clocks, a timer's and the
   proxy's, and a moment between them is not a client returning early. *)
let wait_grace = 0.1
let failf format = Printf.ksprintf failwith format
let json = Yojson.Safe.to_string

let member name = function
  | `Assoc members -> List.assoc_opt name members
  | _ -> None

let string_member name value =
  match member name value with Some (`String s) -> Some s | _ -> None

(* The table of error codes, by its place in specs/src. *)
let codes_table = "errors/codes.json"

(* The error codes a client may report: every section's of the table every
   SDK generates its own from. *)
let vocabulary () =
  match Protocol.json_of codes_table with
  | Some (`Assoc sections) ->
      List.concat_map
        (fun (_, section) ->
          match member "codes" section with
          | Some (`List entries) ->
              List.filter_map (string_member "code") entries
          | _ -> [])
        sections
  | _ -> failwith ("specs/src/" ^ codes_table ^ " is no table")

(* ── Reading a request ───────────────────────────────────────────────── *)

let pathname path = List.hd (String.split_on_char '?' path)

(* What a request's query says: each parameter's value, as text. *)
let queried path =
  List.filter_map
    (function
      (* A `?` or a `&` with nothing after it. *)
      | "", [] -> None
      | name, values -> Some (name, String.concat "," values))
    (Uri.query (Uri.of_string path))

(* How the query of a request for [operation] is not one the spec lets it
   have: each problem, and empty when it is one. *)
let query_problems operation query =
  let declared = Protocol.query_parameters operation in
  let names = List.map fst query in
  List.filter_map
    (fun name ->
      if List.length (List.filter (String.equal name) names) > 1 then
        Some (Printf.sprintf "whose query says %s more than once" name)
      else None)
    (List.sort_uniq String.compare names)
  @ List.filter_map
      (fun (name, value) ->
        match List.assoc_opt name declared with
        | None ->
            Some
              (Printf.sprintf
                 "whose query says %s, which the spec does not declare" name)
        | Some None -> None
        | Some (Some schema) -> (
            match Protocol.refusals schema (`String value) with
            | [] -> None
            | refusals ->
                Some
                  (Printf.sprintf
                     "whose query says a %s the spec does not accept (%s): %S"
                     name
                     (String.concat "; " refusals)
                     value)))
      query

(* The operation the gateway's document declares for a request, and the
   values its path carried. *)
let declared meth path =
  let meth = String.uppercase_ascii meth in
  Option.map
    (fun (template, values) -> (meth ^ " " ^ template, template, values))
    (Protocol.route Gateway meth (pathname path))

let sorted = function
  | `List items -> `List (List.sort compare items)
  | other -> other

(* A subscription by what it means, not by how a client wrote it: an absent
   list is an empty one, and the order of channels, scopes and awaited
   replies carries nothing. *)
let subscription = function
  | `Assoc members ->
      let listed name =
        Option.value ~default:(`List []) (List.assoc_opt name members)
      in
      let scope_of entry =
        match member "scope" entry with
        | Some (`String s) -> s
        | Some other -> json other
        | None -> json entry
      in
      let channels_sorted = function
        | `Assoc entry ->
            `Assoc
              (List.map
                 (fun (key, value) ->
                   if key = "channels" then (key, sorted value) else (key, value))
                 entry)
        | other -> other
      in
      let scoped =
        match listed "scoped" with `List entries -> entries | _ -> []
      in
      `Assoc
        ((match List.assoc_opt "clientId" members with
           | Some id -> [ ("clientId", id) ]
           | None -> [])
        @ [
            ("global", sorted (listed "global"));
            ( "scoped",
              `List
                (List.stable_sort
                   (fun a b -> compare (scope_of a) (scope_of b))
                   (List.map channels_sorted scoped)) );
            ("pendingReplies", sorted (listed "pendingReplies"));
          ])
  | other -> other

(* A request as a case reads it: the operation the spec declares for it,
   and what it carried. *)
type seen = {
  operation : string;
  params : Yojson.Safe.t;
  body : Yojson.Safe.t option;
  token : string option;
}

(* A request the client made of a service, as a fetch step reads it: a bus
   request's payload and correlation id, or the values an HTTP read's path and
   query carried. *)
type asked = {
  fetch : string;
  payload : Yojson.Safe.t option;
  params : Yojson.Safe.t option;
  correlation_id : Yojson.Safe.t option;
  answered : int option;  (** An HTTP read's status. *)
}

let asked_json a =
  `Assoc
    ([ ("fetch", `String a.fetch) ]
    @ List.filter_map
        (fun (key, value) -> Option.map (fun v -> (key, v)) value)
        [
          ("payload", a.payload);
          ("params", a.params);
          ("correlationId", a.correlation_id);
          ("status", Option.map (fun status -> `Int status) a.answered);
        ])

type reports = {
  mutable claimed : int;
  mutable refused : int;
  mutable signalled : int;
  mutable stalled : int;
}

(* An operation started with [as]: its id, the operation, and the arguments
   it was sent. *)
type started = {
  operation : int;
  op : string;
  sent : (string * Yojson.Safe.t) list;
}

(* A frame sent in no trace that a client whose tracer records delivered in
   a trace: the context of the [bus.recv] span it must have exported. *)
type owed = { what : string; channel : string; delivered_in : string }

type run = {
  layer : Places.layer;
  telemetry : Conformance.telemetry option;
      (** The tracer the client runs with: none, one that records every span, or
          one whose sampler drops every span. *)
  world : World.t;
  proxy : Client_proxy.t;
  driver : Driver.t;
  bindings : Bindings.t;
  codes : string list;
  problems : string Dynarray.t;
      (** What the client did outside the spec, whatever the case was about. *)
  participant_token : string;
  participant_client : string;
  client : string;  (** The client's DID. *)
  mutable wire_cursor : int;
  mutable fetch_cursor : int;
      (** In a live case: how many of the client's requests of a service its
          fetch steps have accounted for. *)
  emission_cursor : (string, int) Hashtbl.t;
  mutable state_cursor : int;
  mutable failure_cursor : int;
  frame_cursor : (string, int) Hashtbl.t;
  reports : reports;
      (** In a worker case: how many of each thing the worker reported the case
          has read. *)
  mutable pending : (string * started) list;
      (** Operations started with [as], by name, in the order started. *)
  named : (string, Client_proxy.request) Hashtbl.t;
  listening : (string * int) Dynarray.t;
      (** For each channel the client listens to, the proxy's clock when it
          began. *)
  handed_over : (string * string) Dynarray.t;
      (** In a worker case: each job the backend handed over, with the
          correlation id of the claim it answered. *)
  handed_traceless : string Dynarray.t;
      (** In a worker case: each job the backend handed over by [carry], in a
          frame that carries no trace. *)
  recv_traced : owed Dynarray.t;
      (** Under a tracer that records: each frame sent in no trace, which must
          have been delivered in its [bus.recv] span's context. *)
  elsewhere : string Dynarray.t;
      (** In a worker case: the id of each trace a step's [continuing] had its
          driver run a held job's operation in, the trace of no job. *)
  mutable emitting : string option;
      (** The id of the trace an [emit] given [continuing] was run in, until the
          case reads its [POST /bus/emit]. *)
}

let problem run text = Dynarray.add_last run.problems text

let read run (r : Client_proxy.request) =
  let token =
    match Client_proxy.header r "authorization" with
    | Some bearer when String.starts_with ~prefix:"Bearer " bearer ->
        Some (String.sub bearer 7 (String.length bearer - 7))
    | _ -> None
  in
  match declared r.meth r.path with
  | None ->
      problem run
        (Printf.sprintf "%s %s, which the spec does not declare" r.meth r.path);
      {
        operation = r.meth ^ " " ^ r.path;
        params = `Assoc [];
        body = r.json;
        token;
      }
  | Some (name, template, values) ->
      let operation =
        Protocol.operation Gateway (String.uppercase_ascii r.meth) template
      in
      (match operation.request_body with
      | Some { content; _ } -> (
          match List.assoc_opt "application/json" content with
          | Some media -> (
              match
                Protocol.refusals media.schema
                  (Option.value ~default:`Null r.json)
              with
              | [] -> ()
              | refusals ->
                  problem run
                    (Printf.sprintf
                       "a %s whose body the spec does not accept (%s): %s" name
                       (String.concat "; " refusals)
                       (Bindings.show r.json)))
          | None -> ())
      | None -> ());
      List.iter
        (fun (p : Openapi.parameter) ->
          if p.in_ = Header then
            match Client_proxy.header r p.name with
            | None ->
                if p.required then
                  problem run
                    (Printf.sprintf "a %s without its %s header" name p.name)
            | Some value -> (
                match Protocol.refusals p.schema (`String value) with
                | [] -> ()
                | refusals ->
                    problem run
                      (Printf.sprintf
                         "a %s whose %s header the spec does not accept (%s): \
                          %S"
                         name p.name
                         (String.concat "; " refusals)
                         value)))
        (Protocol.parameters operation);
      let query = queried r.path in
      List.iter
        (fun fault -> problem run (Printf.sprintf "a %s %s" name fault))
        (query_problems operation query);
      {
        operation = name;
        params =
          `Assoc (List.map (fun (k, v) -> (k, `String v)) (values @ query));
        body =
          (if name = "POST /bus/subscribe" then Option.map subscription r.json
           else r.lexical);
        token;
      }

let matcher what (r : Client_proxy.request) =
  match declared r.meth r.path with
  | Some (name, _, _) -> name = what
  | None -> false

let requests run = Dynarray.to_list run.proxy.requests

let is_emit (r : Client_proxy.request) =
  r.meth = "POST" && pathname r.path = "/bus/emit"

(* The client's emits, in order. *)
let emits run = List.filter is_emit (requests run)

(* In a live case: the client's requests of a service, in order: each emit,
   and each read over HTTP. *)
let asked run =
  List.filter
    (fun (r : Client_proxy.request) ->
      is_emit r || not (String.starts_with ~prefix:"/bus/" r.path))
    (requests run)

(* [items] with each told once, in the order first told. *)
let unique items =
  List.rev
    (List.fold_left
       (fun kept item -> if List.mem item kept then kept else item :: kept)
       [] items)

let rec drop n = function
  | _ :: rest when n > 0 -> drop (n - 1) rest
  | list -> list

let rec take n = function
  | x :: rest when n > 0 -> x :: take (n - 1) rest
  | _ -> []

(* ── What a driver reports, as a case reads it ───────────────────────── *)

let failure_json (f : Driver.failure) =
  `Assoc
    (List.filter_map Fun.id
       [
         Option.map (fun c -> ("code", `String c)) f.code;
         Option.map (fun s -> ("status", `Int s)) f.status;
         Option.map
           (fun c ->
             ( "failureClass",
               `String (Tables.Conformance_driver_line.failure_class_value c) ))
           f.failure_class;
       ])

let frame_json (f : Driver.frame) =
  `Assoc
    (List.filter_map Fun.id
       [
         Option.map (fun p -> ("payload", p)) f.payload;
         Option.map (fun c -> ("correlationId", `String c)) f.correlation_id;
         Option.map (fun s -> ("scope", `String s)) f.scope;
         Option.map (fun t -> ("trace", t)) f.trace;
       ])

let state_json : Driver.state -> Yojson.Safe.t = function
  | Pending -> `Assoc [ ("status", `String "pending") ]
  | Ready value -> `Assoc [ ("status", `String "ready"); ("value", value) ]
  | Failed f ->
      `Assoc
        [
          ("status", `String "failed");
          ( "error",
            match failure_json f with
            | `Assoc members ->
                `Assoc (members @ [ ("detail", `String f.detail) ])
            | other -> other );
        ]

let outcome_json : Driver.outcome -> Yojson.Safe.t = function
  | Returned ok -> `Assoc [ ("ok", ok) ]
  | Failure f ->
      `Assoc [ ("error", failure_json f); ("detail", `String f.detail) ]
  | Abandoned -> `Assoc [ ("abandoned", `Bool true) ]
  | Unsupported -> `Assoc [ ("unsupported", `Bool true) ]
  | Misuse why -> `Assoc [ ("misuse", `String why) ]

let in_vocabulary run (f : Driver.failure) =
  match f.code with
  | None -> failf "the client failed with no code at all: %s" f.detail
  | Some code when not (List.mem code run.codes) ->
      failf "the client reported the code %s, which %s does not list (%s)" code
        (Protocol.module_of codes_table)
        f.detail
  | Some _ -> ()

(* A state as a case reads it: a failure by its code, without the SDK's own
   words for it. *)
let observed run : Driver.state -> Yojson.Safe.t = function
  | Failed f ->
      in_vocabulary run f;
      `Assoc [ ("status", `String "failed"); ("error", failure_json f) ]
  | state -> state_json state

let matches run pattern value = Bindings.matches run.bindings pattern value

type expected = {
  returns : Yojson.Safe.t option;
  fails : Yojson.Safe.t option;
  abandoned : bool;
}

let nothing_expected = { returns = None; fails = None; abandoned = false }

let judge run op (outcome : Driver.outcome) expected =
  match outcome with
  | Unsupported -> failf "the driver does not implement %s" op
  | Misuse why ->
      failf "the case asked the driver for a %s it could not act on: %s" op why
  | Abandoned ->
      if not expected.abandoned then
        failf "%s was abandoned; the case expects it to settle on its own" op
  | _ when expected.abandoned ->
      failf "%s settled with %s; abandoned, it was to report nothing" op
        (json (outcome_json outcome))
  | Returned ok -> (
      match (expected.fails, expected.returns) with
      | Some _, _ -> failf "%s succeeded with %s; it was to fail" op (json ok)
      | None, Some pattern -> (
          match matches run pattern (Some ok) with
          | Some difference ->
              failf "%s returned otherwise than expected: %s" op difference
          | None -> ())
      | None, None -> ())
  | Failure f -> (
      match expected.fails with
      | Some pattern -> (
          in_vocabulary run f;
          match matches run pattern (Some (failure_json f)) with
          | Some difference ->
              failf "%s failed otherwise than expected: %s (%s)" op difference
                f.detail
          | None -> ())
      | None -> failf "%s failed: %s (%s)" op (json (failure_json f)) f.detail)

let outcome run id what =
  Driver.outcome ~timeout:wait run.driver id (what ^ " to settle")

(* Everything the client reported before it answers this is read by the time
   it does. *)
let sync run =
  let id = Driver.send run.driver "sync" [] in
  judge run "sync" (outcome run id "sync") nothing_expected

let started run name =
  match List.assoc_opt name run.pending with
  | Some started -> started
  | None -> failf "no operation was started as %s" name

let named run name =
  match Hashtbl.find_opt run.named name with
  | Some r -> r
  | None -> failf "no request was named %s" name

let proxy_until run what probe =
  Client_proxy.until ~timeout:wait run.proxy what probe

let driver_until ?(timeout = wait) run what probe =
  Driver.until ~timeout run.driver what probe

(* A failure of [until] with what the case saw added to it. *)
let explained explain body =
  match body () with
  | value -> value
  | exception Run.Timed_out what -> failwith (what ^ explain ())

(* ── What every case is held to ──────────────────────────────────────── *)

let nothing_unaccounted run ~when_ =
  (* A live case answers for every request the client made of a service,
     and for anything that is neither that nor its stream. *)
  let unaccounted =
    match run.layer with
    | Live ->
        drop run.fetch_cursor (asked run)
        @ List.filter
            (fun (r : Client_proxy.request) ->
              String.starts_with ~prefix:"/bus/" r.path
              && not
                   (List.mem (pathname r.path)
                      [ "/bus/emit"; "/bus/subscribe" ]))
            (requests run)
    | Wire | Worker -> drop run.wire_cursor (requests run)
  in
  match
    List.map
      (fun r ->
        let seen = read run r in
        seen.operation ^ " " ^ Bindings.show seen.body)
      unaccounted
  with
  | [] -> ()
  | extra ->
      failf "the client sent what the case does not account for, %s: %s" when_
        (String.concat "; " extra)

(* A worker has told the suite nothing a step has not read. *)
let nothing_unreported run ~when_ =
  let unread name list from = (name, drop from (Dynarray.to_list list)) in
  List.iter
    (fun (what, more) ->
      if more <> [] then
        failf "the worker said it %s, %s, and the case does not expect it: %s"
          what when_
          (json (`List more)))
    [
      unread "claimed a job" run.driver.claimed run.reports.claimed;
      ( "was refused a claim",
        List.map
          (fun f -> failure_json f)
          (drop run.reports.refused (Dynarray.to_list run.driver.refusals)) );
      ( "signalled a cancellation",
        List.map
          (fun s -> `String s)
          (drop run.reports.signalled (Dynarray.to_list run.driver.signalled))
      );
      ( "stalled",
        List.map
          (fun s -> `String s)
          (drop run.reports.stalled (Dynarray.to_list run.driver.stalled)) );
    ]

(* The frames the gateway sent the client on [channel] since it began
   listening: each event once, in the order it first came, each with the trace
   its payload's trace field carried (definitions/tables/bus/registry.ml
   `trace`), which a receiver takes off before it delivers the payload. *)
let carried run channel since =
  let trace_field = (Protocol.tables ()).bus_registry.trace.field in
  let events =
    List.concat_map
      (fun (r : Client_proxy.request) -> Dynarray.to_list r.events)
      (requests run)
    |> List.filter (fun (e : Client_proxy.event) ->
        e.event = "bus-event" && e.at > since)
    |> List.stable_sort (fun (a : Client_proxy.event) b -> compare a.at b.at)
  in
  let seen = Hashtbl.create 16 in
  List.filter_map
    (fun (e : Client_proxy.event) ->
      let frame =
        match Yojson.Safe.from_string e.data with
        | frame -> frame
        | exception Yojson.Json_error why ->
            failf "a stream carried a bus-event that is not JSON (%s): %s" why
              e.data
      in
      if string_member "channel" frame <> Some channel then None
      else
        match e.id with
        | Some id when Hashtbl.mem seen id -> None
        | id ->
            Option.iter (fun id -> Hashtbl.replace seen id ()) id;
            let payload, trace =
              match member "payload" frame with
              | Some (`Assoc members) ->
                  ( Some (`Assoc (List.remove_assoc trace_field members)),
                    List.assoc_opt trace_field members )
              | payload -> (payload, None)
            in
            Some
              {
                Driver.payload;
                correlation_id = string_member "correlationId" frame;
                scope = string_member "scope" frame;
                trace;
              })
    events

let same_frame (a : Driver.frame) (b : Driver.frame) =
  Bindings.same_option a.payload b.payload
  && a.correlation_id = b.correlation_id
  && a.scope = b.scope

(* A traceparent's trace id, span id and whether its flags say sampled. *)
let traceparent text =
  match String.split_on_char '-' text with
  | [ _version; trace_id; span_id; flags ] -> (
      match int_of_string_opt ("0x" ^ flags) with
      | Some bits -> Some (trace_id, span_id, bits land 1 = 1)
      | None -> None)
  | _ -> None

(* The trace each frame on [channel] was delivered in, against the one it
   was sent in (contract/EVENT-BUS.md § Trace context on a relayed frame), for
   a client running with [telemetry]'s tracer. A frame sent in a trace is
   delivered in that trace. One sent in no trace is received in a [bus.recv]
   span with no parent: it is delivered in that span's context, sampled, when
   the client's tracer records the span, and in no trace when no tracer is
   installed or its sampler drops the span. What is wrong, and each frame
   owed a [bus.recv] span, which can be read only once the client has
   exported. *)
let delivered_traces telemetry channel delivered sent =
  let span = Protocol.recv_span channel in
  let judged =
    List.mapi
      (fun index ((d : Driver.frame), (s : Driver.frame)) ->
        let what = Printf.sprintf "frame %d on %s" (index + 1) channel in
        let parent (f : Driver.frame) =
          Option.map
            (fun trace ->
              match
                Option.bind (string_member "traceparent" trace) (fun text ->
                    Option.map (fun parts -> (text, parts)) (traceparent text))
              with
              | Some read -> Ok read
              | None -> Error (json trace))
            f.trace
        in
        match (parent s, parent d, telemetry) with
        | _, Some (Error trace), _ ->
            Error
              (Printf.sprintf "%s was delivered in %s, no W3C traceparent" what
                 trace)
        | Some (Error trace), _, _ ->
            Error
              (Printf.sprintf "%s was sent in %s, no W3C traceparent" what trace)
        | Some (Ok (sent_in, _)), None, _ ->
            Error
              (Printf.sprintf "%s, sent in the trace %s, was delivered in none"
                 what sent_in)
        | ( Some (Ok (sent_in, (sent_id, _, _))),
            Some (Ok (delivered_in, (delivered_id, _, _))),
            _ ) ->
            if sent_id = delivered_id then Ok None
            else
              Error
                (Printf.sprintf
                   "%s, sent in the trace %s, was delivered in another, %s" what
                   sent_in delivered_in)
        | None, None, Some Conformance.Recorded ->
            Error
              (Printf.sprintf
                 "%s, sent in no trace, was delivered in none, though the \
                  tracer records the %s span it was received in"
                 what span)
        | ( None,
            Some (Ok (delivered_in, (_, _, sampled))),
            Some Conformance.Recorded ) ->
            if sampled then Ok (Some { what; channel; delivered_in })
            else
              Error
                (Printf.sprintf
                   "%s, sent in no trace, was delivered in %s, unsampled, \
                    though the tracer records the %s span it was received in"
                   what delivered_in span)
        | None, Some (Ok (delivered_in, _)), (None | Some Conformance.Dropped)
          ->
            Error
              (Printf.sprintf
                 "%s, sent in no trace, was delivered in %s, though no tracer \
                  records the %s span it was received in"
                 what delivered_in span)
        | None, None, (None | Some Conformance.Dropped) -> Ok None)
      (List.combine delivered sent)
  in
  ( List.filter_map (function Error e -> Some e | Ok _ -> None) judged,
    List.filter_map (function Ok owed -> owed | Error _ -> None) judged )

(* Whether [spans] hold the [bus.recv] span with no parent whose context a
   frame sent in no trace was delivered in. *)
let in_recv_span (spans : Otlp.span list) owed =
  match traceparent owed.delivered_in with
  | Some (trace_id, span_id, _) ->
      let span = Protocol.recv_span owed.channel in
      List.exists
        (fun (s : Otlp.span) ->
          s.name = span && s.parent_span_id = None && s.trace_id = trace_id
          && s.span_id = span_id)
        spans
  | None -> false

let traced run channel delivered sent =
  match delivered_traces run.telemetry channel delivered sent with
  | [], owed -> List.iter (Dynarray.add_last run.recv_traced) owed
  | wrong, _ -> failf "%s" (String.concat "; " wrong)

(* Under a tracer that records: each frame sent in no trace was delivered in
   the context of a [bus.recv] span the client exported with no parent. *)
let received_in_recv_spans run (otlp : Otlp.t) =
  Dynarray.iter
    (fun owed ->
      Run.eventually
        (Printf.sprintf
           "a %s span with no parent, exported with the context %s that %s was \
            delivered in"
           (Protocol.recv_span owed.channel)
           owed.delivered_in owed.what)
        15.0
        (fun () ->
          if in_recv_span (Dynarray.to_list otlp.spans) owed then Some ()
          else None))
    run.recv_traced

(* Wait for the client to have delivered what it was sent, so a frame still
   on its way is not read as one it lost. *)
let settle run =
  Dynarray.iter
    (fun (channel, since) ->
      let expected = List.length (carried run channel since) in
      match
        driver_until ~timeout:5.0 run
          (Printf.sprintf "the %d frames sent on %s to be delivered" expected
             channel) (fun () ->
            if List.length (Driver.frames run.driver channel) >= expected then
              Some ()
            else None)
      with
      | () -> ()
      | exception Run.Timed_out _ -> ())
    run.listening

(* Judge everything the case did not have to state. Called once the driver
   has stopped. *)
let finish run =
  if run.pending <> [] then
    failf "the case never settled %s"
      (String.concat ", " (List.rev_map fst run.pending));
  Option.iter
    (failf
       "the case never read the POST /bus/emit of the emit it ran in a span of \
        the trace %s")
    run.emitting;
  nothing_unaccounted run ~when_:"by the end of the case";
  Dynarray.iter
    (fun (channel, since) ->
      let delivered = Driver.frames run.driver channel in
      let sent = carried run channel since in
      if
        List.length delivered <> List.length sent
        || not (List.for_all2 same_frame delivered sent)
      then
        failf
          "on %s the client delivered %d frames and was sent %d, or they differ:\n\
          \  delivered %s\n\
          \  sent      %s"
          channel (List.length delivered) (List.length sent)
          (json (`List (List.map frame_json delivered)))
          (json (`List (List.map frame_json sent)));
      traced run channel delivered sent;
      let expected =
        Option.value ~default:0 (Hashtbl.find_opt run.frame_cursor channel)
      in
      if List.length delivered <> expected then
        failf "the client delivered %d frames on %s; the case expects %d"
          (List.length delivered) channel expected)
    run.listening;
  nothing_unreported run ~when_:"by the end of the case";
  (match drop run.failure_cursor (Dynarray.to_list run.driver.failures) with
  | [] -> ()
  | unexpected ->
      failf "the error stream carried what the case does not expect: %s"
        (json
           (`List
              (List.map
                 (fun (f : Driver.failure) ->
                   `Assoc
                     [
                       ("failure", failure_json f); ("detail", `String f.detail);
                     ])
                 unexpected))));
  (match Dynarray.to_list run.driver.violations with
  | [] -> ()
  | violations ->
      failf "the driver broke its protocol: %s" (String.concat "; " violations));
  match Dynarray.to_list run.problems with
  | [] -> ()
  | problems ->
      failf "the client sent %s" (String.concat "; " (unique problems))

(* What happened, for a failing case's message. *)
let account run =
  let wire =
    List.mapi
      (fun index (r : Client_proxy.request) ->
        let name =
          match declared r.meth r.path with
          | Some (name, _, _) -> name
          | None -> r.meth ^ " " ^ r.path
        in
        let answered =
          match r.status with
          | None -> "unanswered"
          | Some status ->
              string_of_int status
              ^ if r.answer_lost then ", kept from the client" else ""
        in
        Printf.sprintf "    %s %s → %s %s"
          (if index < run.wire_cursor then " " else "?")
          name answered (Bindings.show r.json))
      (requests run)
  in
  let per list show =
    List.map
      (fun (key, items) ->
        Printf.sprintf "    %s: %s" key
          (json (`List (List.map show (Dynarray.to_list items)))))
      (Dynarray.to_list list)
  in
  let listed list show = json (`List (List.map show (Dynarray.to_list list))) in
  String.concat "\n"
    ([ "  on the wire:" ] @ wire
    @ [
        "  states: " ^ String.concat ", " (Dynarray.to_list run.driver.states);
        "  frames delivered:";
      ]
    @ per run.driver.frames frame_json
    @ [ "  observers:" ]
    @ per run.driver.emissions state_json
    @ [
        "  error stream: "
        ^ listed run.driver.failures (fun f ->
            `Assoc [ ("failure", failure_json f); ("detail", `String f.detail) ]);
      ]
    @ (match run.layer with
      | Worker ->
          [
            "  claimed: " ^ listed run.driver.claimed Fun.id;
            "  refused: " ^ listed run.driver.refusals failure_json;
            "  signalled: " ^ listed run.driver.signalled (fun s -> `String s);
            "  stalled: " ^ listed run.driver.stalled (fun s -> `String s);
          ]
      | Wire | Live -> [])
    @ [ "  the driver's stderr:" ]
    @ List.map (fun line -> "    " ^ line) (Driver.stderr_tail 20 run.driver))

(* ── The backend ─────────────────────────────────────────────────────── *)

(* The trace a reply is sent in: that of the client's request it answers,
   the one that carried [correlation_id], as a service answers in the trace
   of what it answers. None for an emit that answers nothing, or a request
   sent under no trace. *)
let trace_answered run correlation_id =
  match correlation_id with
  | None -> []
  | Some id -> (
      match
        List.find_opt
          (fun (r : Client_proxy.request) ->
            match r.json with
            | Some body -> member "correlationId" body = Some (`String id)
            | None -> false)
          (emits run)
      with
      | None -> []
      | Some asked ->
          List.filter_map
            (fun name ->
              Option.map (fun v -> (name, v)) (Client_proxy.header asked name))
            (Protocol.trace_members ()))

(* The first difference between the [fields] of an upload the Archivist
   recorded and those an [uploaded] or [added] step expects. *)
let fields_difference bindings args fields =
  Bindings.matches bindings
    (Option.value ~default:`Null (List.assoc_opt "fields" args))
    (Some (`Assoc (List.map (fun (k, v) -> (k, `String v)) fields)))

(* That the form of an upload held nothing its route does not take. *)
let nothing_stray what = function
  | [] -> ()
  | strays ->
      failf "%s's form says what its route does not take, or says it again: %s"
        what
        (String.concat ", " strays)

let backend run directive (args : (string * Yojson.Safe.t) list) =
  let word = Conformance.conformance_step_backend_value directive in
  let text name =
    match List.assoc_opt name args with
    | Some (`String s) -> s
    | _ -> failf "backend %s needs %s, a string" word name
  in
  let number name =
    match Option.bind (List.assoc_opt name args) Bindings.number with
    | Some n -> n
    | None -> failf "backend %s needs %s, a number" word name
  in
  let count name = int_of_float (number name) in
  let optional_text name =
    match List.assoc_opt name args with
    | None -> None
    | Some _ -> Some (text name)
  in
  let allowed names =
    match List.filter (fun (name, _) -> not (List.mem name names)) args with
    | [] -> ()
    | strays ->
        failf "backend %s does not take %s" word
          (String.concat ", " (List.map fst strays))
  in
  let emit (body : (string * Yojson.Safe.t) list) =
    let reply =
      Call.call ~token:run.participant_token
        ~json:(`Assoc (body @ [ ("clientId", `String run.participant_client) ]))
        ~headers:
          (trace_answered run
             (match List.assoc_opt "correlationId" body with
             | Some (`String id) -> Some id
             | _ -> None)
          @ [ ("idempotency-key", Fresh.uuid ()) ])
        (World.origin run.world) "POST"
        (Protocol.path Gateway "POST" "/bus/emit")
    in
    if reply.status <> 202 then
      failf "the gateway refused the backend's emit: %d %s" reply.status
        reply.text
  in
  let archivist = run.world.archivist in
  let object_ name =
    match List.assoc_opt name args with
    | Some (`Assoc _ as value) -> value
    | _ -> failf "backend %s needs %s, an object" word name
  in
  match directive with
  | Listen ->
      allowed [ "channels"; "scope" ];
      let channels =
        match List.assoc_opt "channels" args with
        | Some (`List items)
          when List.for_all (function `String _ -> true | _ -> false) items ->
            List.map (function `String s -> s | _ -> assert false) items
        | _ -> failwith "backend listen needs channels, a list of strings"
      in
      let body =
        match optional_text "scope" with
        | None ->
            Bus_stream.subscribe_body ~client_id:run.participant_client
              ~global:channels ()
        | Some scope ->
            Bus_stream.subscribe_body ~client_id:run.participant_client
              ~scoped:[ Bus_stream.scope scope channels ]
              ()
      in
      ignore
        (World.subscribe run.world run.participant_token body : Bus_stream.t)
  | Emit -> (
      allowed [ "channel"; "payload"; "scope"; "correlationId" ];
      let payload = object_ "payload" in
      let scope = optional_text "scope" in
      let correlation_id = optional_text "correlationId" in
      emit
        ([ ("channel", `String (text "channel")); ("payload", payload) ]
        @ (match scope with Some s -> [ ("scope", `String s) ] | None -> [])
        @
        match correlation_id with
        | Some c -> [ ("correlationId", `String c) ]
        | None -> []);
      match
        ( text "channel",
          correlation_id,
          Option.bind (member "response" payload) (member "metadata") )
      with
      | "job:claimed", Some correlation, Some metadata -> (
          match string_member "id" metadata with
          | Some job -> Dynarray.add_last run.handed_over (job, correlation)
          | None -> ())
      | _ -> ())
  | Record ->
      allowed
        [
          "resource";
          "channel";
          "sequence";
          "count";
          "live";
          "payload";
          "enriched";
          "unscoped";
        ];
      let resource = text "resource" in
      let first = count "sequence" in
      let many =
        match List.assoc_opt "count" args with
        | None -> 1
        | Some _ -> count "count"
      in
      let merged base extra =
        match (base, extra) with
        | `Assoc members, Some (`Assoc more) ->
            `Assoc
              (List.filter (fun (k, _) -> not (List.mem_assoc k more)) members
              @ more)
        | _ -> base
      in
      for sequence = first to first + many - 1 do
        let event =
          merged
            (Archivist_standin.stored_event (text "channel") resource sequence)
            (match List.assoc_opt "payload" args with
            | Some (`Assoc _ as payload) ->
                Some (`Assoc [ ("payload", payload) ])
            | _ -> None)
        in
        Hashtbl.replace archivist.events resource
          (Option.value ~default:[] (Hashtbl.find_opt archivist.events resource)
          @ [ event ]);
        (* Published as the record's own service publishes it: with what it
           enriched the event with, and on the resource's scope unless the
           channel is one every client hears. *)
        let published =
          merged event
            (match List.assoc_opt "enriched" args with
            | Some (`Assoc _ as enriched) -> Some enriched
            | _ -> None)
        in
        if List.assoc_opt "live" args = Some (`Bool true) then
          emit
            ([ ("channel", `String (text "channel")); ("payload", published) ]
            @
            if List.assoc_opt "unscoped" args = Some (`Bool true) then []
            else [ ("scope", `String resource) ])
      done
  | Archivist -> (
      allowed [ "replayFails" ];
      match List.assoc_opt "replayFails" args with
      | Some (`Bool fails) -> archivist.mode.replay_fails <- fails
      | _ -> failwith "backend archivist needs replayFails, a boolean")
  | Content ->
      allowed [ "resource"; "mediaType"; "bytes" ];
      let storage_uri = "file://seeded/" ^ text "resource" in
      Hashtbl.replace archivist.resources (text "resource")
        (Archivist_standin.display storage_uri (text "mediaType"));
      Hashtbl.replace archivist.content storage_uri
        (Base64.decode_exn (text "bytes"))
  | Description ->
      allowed [ "resource"; "graph" ];
      Hashtbl.replace archivist.descriptions (text "resource")
        (match List.assoc_opt "graph" args with
        | Some graph -> graph
        | None -> failwith "backend description needs graph")
  | Annotations ->
      allowed [ "resource"; "annotations" ];
      let annotations = object_ "annotations" in
      Hashtbl.replace archivist.annotations (text "resource") (fun () ->
          Some annotations)
  | Representation ->
      allowed [ "resource"; "mediaType"; "rel"; "bytes"; "written" ];
      let bytes = Base64.decode_exn (text "bytes") in
      let checksum = Archivist_standin.sha256 bytes in
      let storage_uri =
        Printf.sprintf "file://seeded/%s/%s" (text "resource") checksum
      in
      Archivist_standin.hold_beside archivist (text "resource")
        (Archivist_standin.file_as ~recorded_as:checksum ~rel:(text "rel")
           storage_uri (text "mediaType"))
        (match List.assoc_opt "written" args with
        | Some _ -> Base64.decode_exn (text "written")
        | None -> bytes)
  | Conversation ->
      allowed [ "conversation"; "answer" ];
      Hashtbl.replace archivist.conversations (text "conversation")
        (object_ "answer")
  | Conversation_run ->
      allowed [ "conversation"; "run"; "answer" ];
      Hashtbl.replace archivist.runs
        (text "conversation", text "run")
        (object_ "answer")
  | Uploaded -> (
      allowed [ "resource"; "fields"; "bytes"; "representations" ];
      match Archivist_standin.recorded_upload archivist (text "resource") with
      | None -> failf "the Archivist recorded no upload as %s" (text "resource")
      | Some (fields, file, recorded, strays, principal) ->
          (match fields_difference run.bindings args fields with
          | Some difference -> failf "the upload's fields differ: %s" difference
          | None -> ());
          nothing_stray "the upload" strays;
          if file <> Base64.decode_exn (text "bytes") then
            failf "the upload's bytes differ: the Archivist stored %d bytes"
              (String.length file);
          let further =
            match List.assoc_opt "representations" args with
            | None -> []
            | Some (`List files) ->
                List.map
                  (function
                    | `String bytes -> Base64.decode_exn bytes
                    | _ ->
                        failwith
                          "backend uploaded's representations are each bytes")
                  files
            | Some _ -> failwith "backend uploaded's representations are a list"
          in
          if recorded <> further then
            failf
              "the upload's further files differ: the Archivist stored [%s], \
               each its bytes' length"
              (String.concat ","
                 (List.map
                    (fun bytes -> string_of_int (String.length bytes))
                    recorded));
          if principal <> run.client then
            failf "the upload was recorded for %s, not the client (%s)"
              principal run.client)
  | Added ->
      allowed [ "resource"; "fields"; "bytes" ];
      let sent =
        List.filter
          (fun (a : Archivist_standin.addition) -> a.added_to = text "resource")
          (Dynarray.to_list archivist.additions)
      in
      let anew =
        List.length
          (List.filter
             (fun (a : Archivist_standin.addition) -> a.added_anew)
             sent)
      in
      if anew <> 1 then
        failf "the Archivist added %d files to %s, not one" anew
          (text "resource");
      List.iter
        (fun (addition : Archivist_standin.addition) ->
          (match fields_difference run.bindings args addition.added_fields with
          | Some difference ->
              failf "the added file's fields differ: %s" difference
          | None -> ());
          nothing_stray "the addition" addition.added_strays;
          if addition.added_file <> Base64.decode_exn (text "bytes") then
            failf "the added file's bytes differ: the Archivist was sent %d"
              (String.length addition.added_file);
          if addition.added_by <> run.client then
            failf "the file was added by %s, not the client (%s)"
              addition.added_by run.client)
        sent
  | Address_opened ->
      allowed [ "url"; "mediaType"; "bytes" ];
      let url = text "url" in
      let base = run.proxy.origin in
      if not (String.starts_with ~prefix:(base ^ "/") url) then
        failf "the address %s is not under the client's base URL, %s" url base;
      let from = String.length base in
      let reply =
        Call.call base "GET" (String.sub url from (String.length url - from))
      in
      if reply.status <> 200 then
        failf "the address %s was answered %d: %s" url reply.status
          (Call.shown reply.text);
      let media_type = Http.Header.get reply.headers "content-type" in
      if media_type <> Some (text "mediaType") then
        failf "the address %s was answered %s, not %s" url
          (Option.value ~default:"no media type" media_type)
          (text "mediaType");
      if reply.text <> Base64.decode_exn (text "bytes") then
        failf "the address %s was answered other bytes: %d of them" url
          (String.length reply.text)
  | Refuse ->
      allowed [ "wire"; "status"; "retryAfter"; "headers"; "body"; "times" ];
      let wire = text "wire" in
      let meth, template =
        match String.index_opt wire ' ' with
        | Some space ->
            ( String.sub wire 0 space,
              String.sub wire (space + 1) (String.length wire - space - 1) )
        | None -> failf "refuse's wire %s is not METHOD /path" wire
      in
      let body =
        match List.assoc_opt "body" args with
        | Some body -> body
        | None -> failwith "backend refuse needs body"
      in
      (* Headers the refusal declares beside these, such as a 401's
         challenge. *)
      let stated =
        match List.assoc_opt "headers" args with
        | None -> []
        | Some (`Assoc headers) ->
            List.map
              (fun (name, value) ->
                match value with
                | `String v -> (String.lowercase_ascii name, v)
                | _ -> failf "refuse's header %s is not a string" name)
              headers
        | Some _ -> failwith "refuse takes headers, an object"
      in
      let headers =
        List.filter
          (fun (name, _) -> not (List.mem_assoc name stated))
          ([ ("content-type", "application/json") ]
          @
          match List.assoc_opt "retryAfter" args with
          | None -> []
          | Some _ ->
              [
                ("retry-after", Bindings.text_of (`Float (number "retryAfter")));
              ])
        @ stated
      in
      let text_body = json body in
      let status = count "status" in
      (* The proxy speaks for the gateway here, so what it says is held to
         what the spec lets a gateway say. *)
      (match
         Call.non_conformance Gateway meth template
           {
             Call.status;
             headers = Http.Header.of_list headers;
             text = text_body;
             json = Some body;
           }
       with
      | [] -> ()
      | off ->
          failf "the case scripts an answer the spec does not allow: %s"
            (String.concat "; " off));
      Client_proxy.answer run.proxy (matcher wire)
        { Serve.status; headers; body = text_body }
        (count "times")
  | Unanswered ->
      allowed [ "wire"; "times" ];
      Client_proxy.leave_unanswered run.proxy
        (matcher (text "wire"))
        (count "times")
  | Answer_lost ->
      allowed [ "wire"; "times" ];
      Client_proxy.lose_answer run.proxy (matcher (text "wire")) (count "times")
  | Hold ->
      allowed [ "wire" ];
      Client_proxy.hold_requests run.proxy (matcher (text "wire"))
  | Release ->
      allowed [];
      Client_proxy.release run.proxy
  | Rechunk ->
      allowed [ "bytes" ];
      Client_proxy.rechunk run.proxy (count "bytes")
  | Carry -> (
      allowed [ "frame"; "id" ];
      let id = Option.map Bindings.text_of (List.assoc_opt "id" args) in
      match List.assoc_opt "frame" args with
      | Some frame -> (
          Client_proxy.carry ?id run.proxy (json frame);
          let payload = member "payload" frame in
          match
            ( string_member "channel" frame,
              Option.bind
                (Option.bind payload (member "response"))
                (member "metadata"),
              Option.bind payload
                (member (Protocol.tables ()).bus_registry.trace.field) )
          with
          | Some "job:claimed", Some metadata, None -> (
              match string_member "id" metadata with
              | Some job -> Dynarray.add_last run.handed_traceless job
              | None -> ())
          | _ -> ())
      | None -> failwith "backend carry needs frame")
  | Cut ->
      allowed [];
      Client_proxy.cut run.proxy
  | Down ->
      allowed [];
      Client_proxy.down run.proxy
  | Up ->
      allowed [];
      Client_proxy.up run.proxy

(* ── The steps ───────────────────────────────────────────────────────── *)

let resolved_with bindings members =
  match Bindings.resolve bindings (`Assoc members) with
  | `Assoc members -> members
  | _ -> assert false

let resolved run = function
  | None -> []
  | Some members -> resolved_with run.bindings members

(* What a backend step hands its directive: its arguments resolved, all but
   the [fields] of [uploaded] and [added], which are what the step expects of
   the upload and are compared as the case writes them. *)
let handed bindings (directive : Conformance.conformance_step_backend) with_ =
  let expected, given =
    List.partition
      (fun (name, _) ->
        List.mem directive [ Conformance.Uploaded; Added ] && name = "fields")
      (Option.value ~default:[] with_)
  in
  expected @ resolved_with bindings given

(* An emit made in a span of [trace] is sent in that span's context, which the
   [traceparent] header carries (contract/EVENT-BUS.md § Trace context on a
   relayed frame): in [trace], and sampled exactly when the client's tracer
   records. Which span id it names is the SDK's to choose, as long as it
   names one. *)
let emitted_in run trace header =
  let sampled = run.telemetry = Some Conformance.Recorded in
  let hex width text =
    String.length text = width
    && String.for_all
         (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false)
         text
  in
  let what = Printf.sprintf "an emit made in a span of the trace %s" trace in
  match header with
  | None -> failf "%s was sent with no traceparent" what
  | Some sent -> (
      match String.split_on_char '-' sent with
      | [ "00"; trace_id; span_id; flags ]
        when hex 32 trace_id && hex 16 span_id
             && span_id <> String.make 16 '0'
             && hex 2 flags ->
          if trace_id <> trace then
            failf "%s was sent with the traceparent %s, in another trace" what
              sent
          else if int_of_string ("0x" ^ flags) land 1 = 1 <> sampled then
            failf
              "%s was sent with the traceparent %s, %s, though the tracer %s"
              what sent
              (if sampled then "unsampled" else "sampled")
              (if sampled then "records every span" else "drops every span")
      | _ ->
          failf "%s was sent with %s, which is no W3C traceparent naming a span"
            what sent)

let operate run (step : Conformance.driver) =
  let args = resolved run step.with_ in
  let args =
    if step.driver = "open" then
      List.filter (fun (k, _) -> k <> "baseUrl") args
      @ [ ("baseUrl", `String run.proxy.origin) ]
      @
      if List.mem_assoc "token" args then []
      else [ ("token", Bindings.get run.bindings "token") ]
    else args
  in
  (* A case listens before anything is sent on the channel, so the clock
     here is before every frame the client could deliver there. *)
  (if step.driver = "listen" then
     match List.assoc_opt "channel" args with
     | Some (`String channel) -> (
         let now = Client_proxy.now run.proxy in
         match
           Dynarray.find_index (fun (c, _) -> c = channel) run.listening
         with
         | Some at -> Dynarray.set run.listening at (channel, now)
         | None -> Dynarray.add_last run.listening (channel, now))
     | _ -> ());
  (match List.assoc_opt "continuing" args with
  | Some (`String carried) -> (
      match traceparent carried with
      | None -> failf "continuing %s is no W3C traceparent" carried
      | Some (trace, _, _) when step.driver = "emit" -> (
          if run.telemetry = None then
            failf
              "an emit given continuing runs in a span, and the case installs \
               no tracer";
          match run.emitting with
          | Some earlier ->
              failf
                "an emit given continuing is run before the case reads the \
                 POST /bus/emit of the one run in the trace %s"
                earlier
          | None -> run.emitting <- Some trace)
      | Some (trace, _, _) -> Dynarray.add_last run.elsewhere trace)
  | _ -> ());
  let id = Driver.send run.driver step.driver args in
  match step.as_ with
  | Some name ->
      if List.mem_assoc name run.pending then failf "%s is already started" name;
      run.pending <-
        run.pending
        @ [ (name, { operation = id; op = step.driver; sent = args }) ];
      (* A driver says at once that it has no such operation, so the case
         learns it here and not at whatever it would have waited for
         next. *)
      sync run;
      if Driver.settled run.driver id = Some Unsupported then
        failf "the driver does not implement %s" step.driver
  | None ->
      judge run step.driver
        (outcome run id step.driver)
        { returns = step.returns; fails = step.fails; abandoned = false }

let wire run (step : Conformance.wire) =
  if run.layer = Live then
    failwith "a live case accounts for the wire with fetch and scopes, not wire";
  let index = run.wire_cursor in
  let r =
    proxy_until run ("the client's next request, a " ^ step.wire) (fun () ->
        if index < Dynarray.length run.proxy.requests then
          Some (Dynarray.get run.proxy.requests index)
        else None)
  in
  run.wire_cursor <- run.wire_cursor + 1;
  let seen = read run r in
  if seen.operation <> step.wire then
    failf "the client's next request is a %s (%s), not a %s" seen.operation
      (Bindings.show seen.body) step.wire;
  let at = Option.value ~default:Conformance.Answer step.at in
  if at <> Arrival then (
    proxy_until run
      ("the " ^ step.wire ^ " to be answered")
      (fun () -> Option.map ignore r.status);
    (* An answer the client has not had yet is not one the next step may
       cut: a [down] or [cut] would leave the client a closed connection
       and no answer, and it would rightly send the request again. *)
    proxy_until run
      ("the answer to the " ^ step.wire ^ " to reach the client")
      (fun () ->
        if r.closed || r.delivery <> Client_proxy.Unwritten then Some ()
        else None));
  if at = Live then
    proxy_until run
      ("the " ^ step.wire ^ " stream to catch up")
      (fun () ->
        if
          Dynarray.exists
            (fun (e : Client_proxy.event) -> e.event = "ping")
            r.events
        then Some ()
        else None);
  if step.answer <> None then
    proxy_until run ("the answer to the " ^ step.wire) (fun () ->
        Option.map ignore r.answer);
  List.iter
    (fun (field, pattern, value) ->
      match pattern with
      | None -> ()
      | Some pattern -> (
          match matches run pattern value with
          | Some difference ->
              failf "the %s differs in its %s: %s" step.wire field difference
          | None -> ()))
    [
      ( "status",
        Option.map (fun s -> `Int s) step.status,
        Option.map (fun s -> `Int s) r.status );
      ("params", step.params, Some seen.params);
      ("body", step.body, seen.body);
      ("token", step.token, Option.map (fun t -> `String t) seen.token);
      ( "headers",
        Option.map (fun h -> `Assoc h) step.headers,
        Option.map
          (fun headers ->
            `Assoc
              (List.filter_map
                 (fun (name, _) ->
                   Option.map
                     (fun v -> (name, `String v))
                     (Client_proxy.header r name))
                 headers))
          step.headers );
      ("answer", step.answer, r.answer);
    ];
  (match run.emitting with
  | Some trace when step.wire = "POST /bus/emit" ->
      run.emitting <- None;
      emitted_in run trace (Client_proxy.header r "traceparent")
  | _ -> ());
  Option.iter
    (fun earlier_name ->
      let earlier = named run earlier_name in
      match earlier.answered with
      | Some answered when answered <= r.arrived -> ()
      | _ ->
          failf "the %s arrived before %s was answered" step.wire earlier_name)
    step.follows;
  Option.iter
    (fun refused_name ->
      let refused = named run refused_name in
      match (refused.retry_after, refused.answered_at) with
      | Some retry_after, Some answered_at ->
          let waited = r.arrived_at -. answered_at in
          if waited < retry_after -. wait_grace then
            failf
              "the %s came %.0f ms after %s was refused, which stated \
               Retry-After: %s"
              step.wire (waited *. 1000.0) refused_name
              (Bindings.text_of (`Float retry_after))
      | _ -> failf "%s was not answered with a Retry-After" refused_name)
    step.waited;
  Option.iter (fun name -> Hashtbl.replace run.named name r) step.as_

(* The client's next requests of a service are these, in whatever order it
   made them. *)
let fetches run (steps : Conformance.conformance_step_fetches_item list) =
  let from = run.fetch_cursor in
  let n = List.length steps in
  let what =
    String.concat ", "
      (List.map
         (fun (step : Conformance.conformance_step_fetches_item) ->
           match step with
           | Bus_fetch { fetch; _ } -> fetch
           | Http_fetch { fetch; _ } -> fetch)
         steps)
  in
  let records =
    proxy_until run
      (Printf.sprintf "the client's next %s: %s"
         (if n = 1 then "request" else Printf.sprintf "%d requests" n)
         what)
      (fun () ->
        let next = take n (drop from (asked run)) in
        if
          List.length next = n
          && List.for_all
               (fun (r : Client_proxy.request) -> r.status <> None)
               next
        then Some next
        else None)
  in
  run.fetch_cursor <- run.fetch_cursor + n;
  let made =
    ref
      (List.map
         (fun (r : Client_proxy.request) ->
           let seen = read run r in
           let status = Option.get r.status in
           if seen.operation <> "POST /bus/emit" then
             {
               fetch = seen.operation;
               payload = None;
               params = Some seen.params;
               correlation_id = None;
               answered = Some status;
             }
           else (
             if status <> 202 then
               failf "the gateway answered %s with %d" (Bindings.show seen.body)
                 status;
             match Option.bind seen.body (member "correlationId") with
             | Some (`String _ as correlation_id) ->
                 let body = Option.get seen.body in
                 {
                   fetch =
                     (match member "channel" body with
                     | Some channel -> Bindings.text_of channel
                     | None -> "undefined");
                   payload = member "payload" body;
                   params = None;
                   correlation_id = Some correlation_id;
                   answered = None;
                 }
             | _ ->
                 failf
                   "the client's request %s carries no correlation id, so \
                    nothing can answer it"
                   (Bindings.show seen.body)))
         records)
  in
  List.iter
    (fun (step : Conformance.conformance_step_fetches_item) ->
      let fetch, wanted, field, as_, status =
        match step with
        | Bus_fetch { fetch; payload; as_ } ->
            (fetch, payload, (fun a -> a.payload), Some as_, None)
        | Http_fetch { fetch; params; status } ->
            ( fetch,
              params,
              (fun a -> a.params),
              None,
              Some (Option.value status ~default:200) )
      in
      let rec pick before = function
        | [] ->
            failf "none of the client's next requests is a %s%s: it made %s"
              fetch
              (match wanted with
              | None -> ""
              | Some w -> " with " ^ json (Bindings.resolve run.bindings w))
              (json (`List (List.map asked_json !made)))
        | a :: rest ->
            if
              a.fetch = fetch
              &&
              match wanted with
              | None -> true
              | Some w -> matches run w (field a) = None
            then (
              made := List.rev_append before rest;
              a)
            else pick (a :: before) rest
      in
      let request = pick [] !made in
      if request.answered <> status then
        failf "the client's request was answered otherwise than with %s: %s"
          (match status with Some s -> string_of_int s | None -> "a reply")
          (json (asked_json request));
      Option.iter
        (fun name ->
          Bindings.bind run.bindings name
            (Option.value ~default:`Null request.correlation_id))
        as_)
    steps

(* The observer comes to hold the state: the first it reports, from where
   the case has read to, that is it. *)
let reaches run observer pattern =
  let from =
    Option.value ~default:0 (Hashtbl.find_opt run.emission_cursor observer)
  in
  let seen = ref [] in
  let at =
    explained
      (fun () ->
        "; since the case last read it, it reported " ^ json (`List !seen))
      (fun () ->
        driver_until run (observer ^ " to reach that state") (fun () ->
            seen :=
              List.map (observed run)
                (drop from (Driver.emissions run.driver observer));
            let rec find index = function
              | [] -> None
              | state :: rest ->
                  if matches run pattern (Some state) = None then
                    Some (from + index)
                  else find (index + 1) rest
            in
            find 0 !seen))
  in
  Hashtbl.replace run.emission_cursor observer (at + 1)

(* The next thing of its kind the worker reported is this one. *)
let reported run ~what ~cursor ~bump said to_json pattern =
  let at = cursor () in
  let next =
    driver_until run ("the next " ^ what) (fun () ->
        if Dynarray.length said > at then Some (to_json (Dynarray.get said at))
        else None)
  in
  bump ();
  match matches run pattern (Some next) with
  | Some difference -> failf "the next %s differs: %s" what difference
  | None -> ()

let scopes run expected =
  let expected =
    List.sort compare
      (List.map
         (fun scope -> Bindings.text_of (Bindings.resolve run.bindings scope))
         expected)
  in
  let named = ref [] in
  explained
    (fun () ->
      Printf.sprintf ": it names %s, not %s"
        (json (`List (List.map (fun s -> `String s) !named)))
        (json (`List (List.map (fun s -> `String s) expected))))
    (fun () ->
      proxy_until run "the stream to name those scopes" (fun () ->
          (* One stream, and caught up: an event published next cannot race
             the subscription, and no stream it superseded is still open to
             carry the event a second time. *)
          let open_ =
            List.filter
              (fun (r : Client_proxy.request) ->
                r.path = "/bus/subscribe" && r.status = Some 200 && not r.closed)
              (requests run)
          in
          let body =
            match open_ with
            | [ stream ]
              when Dynarray.exists
                     (fun (e : Client_proxy.event) -> e.event = "ping")
                     stream.events ->
                Option.map subscription stream.json
            | _ -> None
          in
          (named :=
             match Option.bind body (member "scoped") with
             | Some (`List entries) ->
                 List.map
                   (fun entry ->
                     match member "scope" entry with
                     | Some scope -> Bindings.text_of scope
                     | None -> Bindings.text_of entry)
                   entries
             | _ -> []);
          if !named = expected then Some () else None))

let step run (step : Conformance.conformance_step) =
  match step with
  | Let { let_ } ->
      List.iter
        (fun (name, value) ->
          Bindings.bind run.bindings name (Bindings.resolve run.bindings value))
        let_
  | Driver driver -> operate run driver
  | Abandon { abandon } ->
      let { operation = id; _ } = started run abandon in
      let sent = Driver.send run.driver "abandon" [ ("request", `Int id) ] in
      judge run "abandon" (outcome run sent "abandon") nothing_expected
  | Settles { settles; returns; fails; abandoned } ->
      let { operation = id; op; _ } = started run settles in
      run.pending <- List.remove_assoc settles run.pending;
      judge run op
        (outcome run id (Printf.sprintf "%s (%s)" op settles))
        { returns; fails; abandoned = Option.is_some abandoned }
  | Wire w -> wire run w
  | Carried { carried; is } ->
      let stream = named run carried in
      let difference = ref None in
      explained
        (fun () ->
          match !difference with
          | None -> ": it carried no frames"
          | Some d -> "; the last it carried differs: " ^ d)
        (fun () ->
          proxy_until run
            ("the stream " ^ carried ^ " to carry that frame")
            (fun () ->
              Dynarray.to_list stream.events
              |> List.find_map (fun (e : Client_proxy.event) ->
                  if e.event <> "bus-event" then None
                  else (
                    difference :=
                      matches run is (Some (Yojson.Safe.from_string e.data));
                    if !difference = None then Some () else None))))
  | Closed { closed } ->
      let r = named run closed in
      proxy_until run (closed ^ " to close") (fun () ->
          if r.closed then Some () else None);
      if r.status <> None && not r.answer_lost then
        failf
          "%s was answered %d before it closed; it was to close with no answer \
           reaching the client"
          closed (Option.get r.status)
  | Progress { progress } ->
      let { operation = id; op; sent = arguments } = started run progress in
      let reports () = Driver.progress run.driver id in
      (* What an SDK counts is its sources' bytes, never the body around
         them: those of the file and of each further one, as one. An [upload]
         states its lengths, so every report says how many bytes there are,
         the bytes the case gave it, and all of it is that many. An [upload-unsized] states none, so no report says, and all of
         it is those bytes too. *)
      let stated =
        match op with
        | "upload" -> true
        | "upload-unsized" -> false
        | other -> failf "%s is a %s, which reports no progress" progress other
      in
      let bytes_of what arguments =
        match List.assoc_opt "bytes" arguments with
        | Some (`String bytes) -> String.length (Base64.decode_exn bytes)
        | _ -> failf "%s was given no bytes" what
      in
      let further =
        match List.assoc_opt "representations" arguments with
        | None -> []
        | Some (`List further) -> further
        | Some _ -> failf "%s was given no list of representations" progress
      in
      let given =
        List.fold_left
          (fun given representation ->
            match representation with
            | `Assoc arguments ->
                given + bytes_of (progress ^ "'s representation") arguments
            | _ -> failf "%s was given a representation of no members" progress)
          (bytes_of progress arguments)
          further
      in
      let total =
        if stated then (
          let total =
            driver_until run (progress ^ " to report its total") (fun () ->
                match reports () with
                | (_, Some total) :: _ -> Some total
                | (_, None) :: _ ->
                    failf "%s states its length, and reported no total" progress
                | [] -> None)
          in
          if total <> given then
            failf "%s was given %d bytes, and reported a total of %d" progress
              given total;
          Some total)
        else None
      in
      let all_sent sent = sent = given in
      driver_until run (progress ^ " to report all of it sent") (fun () ->
          match List.rev (reports ()) with
          | (sent, _) :: _ when all_sent sent -> Some ()
          | _ -> None);
      ignore
        (List.fold_left
           (fun before (sent, of_) ->
             (match (total, of_) with
             | None, Some of_ ->
                 failf "%s states no length, and reported a total of %d bytes"
                   progress of_
             | Some total, Some of_ when of_ <> total ->
                 failf "%s reported a total of %d bytes, then of %d" progress
                   total of_
             | Some total, None ->
                 failf "%s reported a total of %d bytes, then none" progress
                   total
             | _ -> ());
             if sent < before then
               failf "%s reported %d bytes sent after %d" progress sent before;
             (match total with
             | Some total when sent > total ->
                 failf "%s reported %d of %d bytes" progress sent total
             | _ -> ());
             sent)
           0 (reports ())
          : int)
  | Reaches { reaches = observer; state } -> reaches run observer state
  | Holds { holds; state } -> (
      sync run;
      let states = Driver.emissions run.driver holds in
      match List.rev states with
      | [] -> failf "%s has reported no state" holds
      | latest :: _ ->
          (match matches run state (Some (observed run latest)) with
          | Some difference ->
              failf "%s no longer holds that state: %s" holds difference
          | None -> ());
          Hashtbl.replace run.emission_cursor holds (List.length states))
  | State { state } ->
      let word = Conformance.connection_state_value state in
      let at =
        driver_until run
          (Printf.sprintf "the state %s (reported since: %s)" word
             (match
                drop run.state_cursor (Dynarray.to_list run.driver.states)
              with
             | [] -> "none"
             | since -> String.concat ", " since))
          (fun () ->
            let rec find at =
              if at >= Dynarray.length run.driver.states then None
              else if Dynarray.get run.driver.states at = word then Some at
              else find (at + 1)
            in
            find run.state_cursor)
      in
      run.state_cursor <- at + 1
  | Stays { stays } -> (
      sync run;
      let word = Conformance.connection_state_value stays in
      (match drop run.state_cursor (Dynarray.to_list run.driver.states) with
      | [] -> ()
      | since ->
          failf
            "the transport did not stay %s: since the case last read its state \
             it reported %s"
            word (String.concat ", " since));
      match Dynarray.find_last run.driver.states with
      | Some last when last = word -> ()
      | last ->
          failf "the transport is %s, not %s"
            (Option.value ~default:"in no state" last)
            word)
  | Frames { frames; count } ->
      let cursor =
        Option.value ~default:0 (Hashtbl.find_opt run.frame_cursor frames)
      in
      driver_until run (Printf.sprintf "%d more frames on %s" count frames)
        (fun () ->
          if List.length (Driver.frames run.driver frames) >= cursor + count
          then Some ()
          else None);
      Hashtbl.replace run.frame_cursor frames (cursor + count)
  | Frame { frame = channel; is } -> (
      let cursor =
        Option.value ~default:0 (Hashtbl.find_opt run.frame_cursor channel)
      in
      let frame =
        driver_until run ("a frame on " ^ channel) (fun () ->
            List.nth_opt (Driver.frames run.driver channel) cursor)
      in
      Hashtbl.replace run.frame_cursor channel (cursor + 1);
      match matches run is (Some (frame_json frame)) with
      | Some difference ->
          failf "the next frame on %s differs: %s" channel difference
      | None -> ())
  | Error { error } -> (
      let cursor = run.failure_cursor in
      let failure =
        driver_until run "a failure on the error stream" (fun () ->
            if Dynarray.length run.driver.failures > cursor then
              Some (Dynarray.get run.driver.failures cursor)
            else None)
      in
      run.failure_cursor <- run.failure_cursor + 1;
      in_vocabulary run failure;
      match matches run error (Some (failure_json failure)) with
      | Some difference ->
          failf "the next failure on the error stream differs: %s (%s)"
            difference failure.detail
      | None -> ())
  | Backend { backend = directive; with_; _ } ->
      backend run directive (handed run.bindings directive with_)
  | Quiet { quiet } ->
      Run.sleep (float_of_int quiet /. 1000.0);
      let when_ = Printf.sprintf "within %d ms" quiet in
      nothing_unaccounted run ~when_;
      (* A worker that is quiet has also said nothing the case has not read:
         a cancellation signalled too soon is told once, and would otherwise
         pass for the one a later step expects. *)
      if run.layer = Worker then nothing_unreported run ~when_
  | Observe
      {
        observe =
          {
            query;
            resource;
            annotation;
            conversation;
            run = of_run;
            search;
            filters;
          };
        as_;
      } ->
      let query =
        `Assoc
          (("query", `String query)
          :: List.filter_map
               (fun (key, value) -> Option.map (fun v -> (key, v)) value)
               [
                 ("resource", resource);
                 ("annotation", annotation);
                 ("conversation", conversation);
                 ("run", of_run);
                 ("search", search);
                 ("filters", filters);
               ])
      in
      let id =
        Driver.send run.driver "observe"
          [
            ("observer", `String as_);
            ("query", Bindings.resolve run.bindings query);
          ]
      in
      judge run "observe" (outcome run id "observe") nothing_expected
  | Leave { leave } ->
      let id =
        Driver.send run.driver "unobserve" [ ("observer", `String leave) ]
      in
      judge run "unobserve" (outcome run id "unobserve") nothing_expected
  | Completes { completes } ->
      driver_until run (completes ^ "'s live query to complete") (fun () ->
          if List.mem completes run.driver.completed then Some () else None)
  | Bus_fetch fetch -> fetches run [ Bus_fetch fetch ]
  | Http_fetch fetch -> fetches run [ Http_fetch fetch ]
  | Fetches { fetches = steps } -> fetches run steps
  | Claimed { claimed } ->
      reported run ~what:"job the worker claims"
        ~cursor:(fun () -> run.reports.claimed)
        ~bump:(fun () -> run.reports.claimed <- run.reports.claimed + 1)
        run.driver.claimed Fun.id claimed
  | Refused { refused } -> (
      let at = run.reports.refused in
      let failure =
        driver_until run "the worker to report a refused claim" (fun () ->
            if Dynarray.length run.driver.refusals > at then
              Some (Dynarray.get run.driver.refusals at)
            else None)
      in
      run.reports.refused <- run.reports.refused + 1;
      (* A refusal the worker made itself carries no code; one the bus made
         carries one of the table's. *)
      if failure.code <> None then in_vocabulary run failure;
      match matches run refused (Some (failure_json failure)) with
      | Some difference ->
          failf "the next refusal the worker reports differs: %s (%s)"
            difference failure.detail
      | None -> ())
  | Signalled { signalled } ->
      reported run ~what:"cancellation the worker signals"
        ~cursor:(fun () -> run.reports.signalled)
        ~bump:(fun () -> run.reports.signalled <- run.reports.signalled + 1)
        run.driver.signalled
        (fun job -> `String job)
        signalled
  | Stalled { stalled } ->
      reported run ~what:"stall the worker reports"
        ~cursor:(fun () -> run.reports.stalled)
        ~bump:(fun () -> run.reports.stalled <- run.reports.stalled + 1)
        run.driver.stalled
        (fun job -> `String job)
        stalled
  | Scopes { scopes = expected } -> scopes run expected

(* What a worker did against WORKER-CONTRACT T1, read from the trace each
   message it sent was sent in and, where its tracer records, from the spans
   it exported: those that carry a job.id, which its driver, standing in for
   a worker's code, opened around each job it was handed, and the span it
   read each reply in. A job handed over in no trace has a trace of its own
   whatever tracer the worker runs with; the rest is held where the tracer
   records. *)
let traces run (otlp : Otlp.t option) =
  let against = Dynarray.create () in
  let said text = Dynarray.add_last against text in
  let recorded =
    match (run.telemetry, otlp) with
    | Some Conformance.Recorded, Some otlp -> Some otlp
    | _ -> None
  in
  let sent_in (r : Client_proxy.request) =
    Option.bind (Client_proxy.header r "traceparent") traceparent
  in
  let trace_of r = Option.map (fun (trace, _, _) -> trace) (sent_in r) in
  let claims =
    List.filter_map
      (fun (r : Client_proxy.request) ->
        match r.json with
        | Some body when string_member "channel" body = Some "job:claim" ->
            Some (member "correlationId" body, trace_of r)
        | _ -> None)
      (emits run)
  in
  let spans =
    match recorded with
    | None -> []
    | Some otlp ->
        List.filter_map
          (fun (span : Otlp.span) ->
            match List.assoc_opt "job.id" span.attributes with
            | Some (Otlp.Text job) -> Some (job, span.trace_id, span.name)
            | _ -> None)
          (Dynarray.to_list otlp.spans)
  in
  let handed correlation =
    Option.map fst
      (Dynarray.find_opt
         (fun (_, c) -> Some (`String c) = correlation)
         run.handed_over)
  in
  if recorded <> None then (
    List.iteri
      (fun index (correlation, trace) ->
        let nth = Printf.sprintf "claim %d" (index + 1) in
        match trace with
        | None -> said ("sent " ^ nth ^ " under no trace")
        | Some trace ->
            (match
               List.find_index (fun (_, other) -> other = Some trace) claims
             with
            | Some earlier when earlier < index ->
                said
                  (Printf.sprintf "sent %s in the trace of claim %d" nth
                     (earlier + 1))
            | _ -> ());
            let job = handed correlation in
            List.iter
              (fun (span_job, span_trace, name) ->
                if Some span_job <> job && span_trace = trace then
                  said
                    (Printf.sprintf
                       "sent %s in the trace of its %s span for %s, a job that \
                        claim did not hand over"
                       nth name span_job))
              spans)
      claims;
    (* A span is exported once it has ended, and a driver ends a job's when
       it has settled the job. *)
    let settled =
      List.filter_map
        (fun (r : Client_proxy.request) ->
          match r.json with
          | Some body
            when List.mem
                   (Option.value ~default:"" (string_member "channel" body))
                   [ "job:complete"; "job:fail"; "job:cancel" ] ->
              Option.bind (member "payload" body) (member "jobId")
          | _ -> None)
        (emits run)
    in
    Dynarray.iter
      (fun (job, correlation) ->
        let trace =
          match
            List.find_opt (fun (c, _) -> c = Some (`String correlation)) claims
          with
          | Some (_, trace) -> trace
          | None ->
              failf
                "the backend handed %s over in answer to no claim the worker \
                 sent"
                job
        in
        let own = List.filter (fun (j, _, _) -> j = job) spans in
        if own = [] && List.mem (`String job) settled then
          said
            (Printf.sprintf
               "exported no span carrying job.id %s: a driver runs each job it \
                is handed in a span that carries it"
               job);
        List.iter
          (fun (_, span_trace, name) ->
            if Some span_trace <> trace then
              said
                (Printf.sprintf
                   "ran %s in a %s span of the trace %s, not of the trace of \
                    the claim that handed it over (%s)"
                   job name span_trace
                   (Option.value ~default:"none" trace)))
          own)
      run.handed_over);
  (* A job handed over in no trace has one of its own all the same: each
     message the worker sent of it, in one trace, which is no claim's and no
     other such job's. Its tracer begins it as the span it read the reply in,
     with no parent, so it is sampled where the tracer records that span and
     unsampled where none does; and the driver's spans for it are in it. *)
  let claim_traces = List.filter_map snd claims in
  let claimed_span = Protocol.recv_span "job:claimed" in
  let fresh =
    Dynarray.to_list run.handed_traceless
    |> List.map (fun job ->
        ( job,
          List.filter_map
            (fun (r : Client_proxy.request) ->
              match r.json with
              | Some body
                when Option.bind (member "payload" body) (member "jobId")
                     = Some (`String job) ->
                  Some
                    ( Option.value ~default:"a message"
                        (string_member "channel" body),
                      sent_in r )
              | _ -> None)
            (emits run) ))
  in
  List.iter
    (fun (job, sent) ->
      List.iter
        (fun (channel, trace) ->
          match trace with
          | None ->
              said
                (Printf.sprintf
                   "sent %s of %s, a job handed over in no trace, under no \
                    trace"
                   channel job)
          | Some (_, _, sampled) ->
              if recorded <> None && not sampled then
                said
                  (Printf.sprintf
                     "sent %s of %s, a job handed over in no trace, unsampled, \
                      though the tracer records the %s span it read the job in"
                     channel job claimed_span)
              else if recorded = None && sampled then
                said
                  (Printf.sprintf
                     "sent %s of %s, a job handed over in no trace, sampled, \
                      though no tracer records the %s span it read the job in"
                     channel job claimed_span))
        sent;
      let traces =
        List.filter_map
          (fun (_, trace) -> Option.map (fun (id, _, _) -> id) trace)
          sent
      in
      match List.sort_uniq compare traces with
      | [] -> ()
      | [ trace ] ->
          (match List.find_index (fun claim -> claim = trace) claim_traces with
          | Some index ->
              said
                (Printf.sprintf
                   "sent the messages of %s, a job handed over in no trace, in \
                    the trace of claim %d"
                   job (index + 1))
          | None -> ());
          List.iter
            (fun (other, others) ->
              if
                other <> job
                && List.exists
                     (fun (_, t) ->
                       Option.map (fun (id, _, _) -> id) t = Some trace)
                     others
              then
                said
                  (Printf.sprintf
                     "sent the messages of %s and of %s, two jobs handed over \
                      in no trace, in one trace"
                     job other))
            fresh;
          Option.iter
            (fun (otlp : Otlp.t) ->
              if
                not
                  (Dynarray.exists
                     (fun (s : Otlp.span) ->
                       s.name = claimed_span && s.parent_span_id = None
                       && s.trace_id = trace)
                     otlp.spans)
              then
                said
                  (Printf.sprintf
                     "sent the messages of %s, a job handed over in no trace, \
                      in the trace %s, which no %s span it exported with no \
                      parent begins"
                     job trace claimed_span))
            recorded;
          List.iter
            (fun (span_job, span_trace, name) ->
              if span_job = job && span_trace <> trace then
                said
                  (Printf.sprintf
                     "ran %s in a %s span of the trace %s, not of the trace \
                      its messages were sent in (%s)"
                     job name span_trace trace))
            spans
      | _ ->
          said
            (Printf.sprintf
               "sent the messages of %s, a job handed over in no trace, in \
                more than one trace"
               job))
    fresh;
  (* A held job's operation its driver ran in another trace, as a worker's
     code serving something else does, sends its message in the job's trace
     all the same: no message of a job is in a trace a step's [continuing]
     named. A tracer that records exports the driver's span in that trace, so
     a driver that did not enter it is told apart from a worker that left
     it. *)
  Dynarray.iter
    (fun trace ->
      List.iter
        (fun (r : Client_proxy.request) ->
          match r.json with
          | Some body
            when Option.bind (member "payload" body) (member "jobId") <> None
                 && trace_of r = Some trace ->
              said
                (Printf.sprintf
                   "sent %s of %s in the trace %s its driver ran the job's \
                    operation in, which is no job's"
                   (Option.value ~default:"a message"
                      (string_member "channel" body))
                   (match
                      Option.bind (member "payload" body) (member "jobId")
                    with
                   | Some (`String job) -> job
                   | _ -> "a job")
                   trace)
          | _ -> ())
        (emits run);
      Option.iter
        (fun (otlp : Otlp.t) ->
          if
            not
              (Dynarray.exists
                 (fun (s : Otlp.span) -> s.trace_id = trace)
                 otlp.spans)
          then
            said
              (Printf.sprintf
                 "exported no span in the trace %s, which a step's continuing \
                  had its driver run an operation in"
                 trace))
        recorded)
    run.elsewhere;
  (* A message a worker's code sends from inside its span for a job is sent
     in a span that span holds, so a worker's spans for a job hold its
     messages. Held where the tracer records and the case runs every
     operation of a job in the driver's span for it: none in another trace. *)
  (match recorded with
  | Some otlp when Dynarray.length run.elsewhere = 0 ->
      let exported = Dynarray.to_list otlp.spans in
      let parent_of id =
        Option.bind
          (List.find_opt (fun (s : Otlp.span) -> s.span_id = id) exported)
          (fun (s : Otlp.span) -> s.parent_span_id)
      in
      let opened_for job =
        List.filter_map
          (fun (s : Otlp.span) ->
            match List.assoc_opt "job.id" s.attributes with
            | Some (Otlp.Text j) when j = job -> Some s.span_id
            | _ -> None)
          exported
      in
      (* Each span's parent, up to a bound, so a cycle a broken exporter
         reports cannot hang the suite. *)
      let rec held_by spans depth id =
        List.mem id spans
        || depth > 0
           &&
           match parent_of id with
           | Some parent -> held_by spans (depth - 1) parent
           | None -> false
      in
      List.iter
        (fun (r : Client_proxy.request) ->
          match (r.json, sent_in r) with
          | Some body, Some (_, span, _) -> (
              match Option.bind (member "payload" body) (member "jobId") with
              | Some (`String job) -> (
                  match opened_for job with
                  | [] -> ()
                  | spans ->
                      if not (held_by spans 64 span) then
                        said
                          (Printf.sprintf
                             "sent %s of %s in the span %s, which no span its \
                              driver opened for the job holds, though the \
                              driver sent it from that span"
                             (Option.value ~default:"a message"
                                (string_member "channel" body))
                             job span))
              | _ -> ())
          | _ -> ())
        (emits run)
  | _ -> ());
  Dynarray.to_list against

(* What a case can name before its first step (conformance/sdk/README.md,
   "Values"). *)
module Start = struct
  type t = {
    world : World.t;
    layer : Places.layer;
    subject : string;
    participant_did : string;
    participant_roles : string list;
  }

  let person { world; subject; _ } =
    `String
      (World.person world ~claims:[ ("jti", `String (Fresh.uuid ())) ] subject)

  (* A worker signs in as an agent whose token carries the worker role; every
     other client is a person. *)
  let token start =
    match start.layer with
    | Places.Worker ->
        `String
          (fst
             (World.worker start.world ("conformance-worker-" ^ Fresh.uuid ())))
    | Wire | Live -> person start

  let texts of_ = `List (List.map (fun text -> `String text) of_)

  (* [count] ids that begin [kind], named [name] and their place, no other
     case's. They are made in name order, so a case can write a subscription's
     scopes in the order the suite reads them. *)
  let ids name kind count =
    List.init count (fun at ->
        ( Printf.sprintf "%s%d" name (at + 1),
          fun (_ : t) ->
            `String (Printf.sprintf "%s-%d-%s" kind (at + 1) (Fresh.uuid ())) ))

  (* Each name, with its value. A case that took one for a value of its own
     could never begin. *)
  let given : (string * (t -> Yojson.Safe.t)) list =
    [
      ("token", token);
      ("token2", person);
      ( "client",
        fun start -> `String (World.person_did start.world start.subject) );
      ("participant", fun start -> `String start.participant_did);
      ("participantRoles", fun start -> texts start.participant_roles);
      ( "resourceScopedChannels",
        fun _ ->
          texts
            (List.sort compare (Protocol.tables ()).bus_registry.audience.scoped)
      );
    ]
    @ ids "r" "res" 3 @ ids "a" "ann" 2 @ ids "talk" "conv" 2
end

(* Run [case] against the driver [command] starts, on [world]'s gateway.
   Fails on the first thing a conforming client would not have done. *)
let run_case world command (case : Corpus.case) =
  let layer = case.layer in
  let proxy = Client_proxy.start (World.origin world) in
  let otlp = Option.map (fun _ -> Otlp.start ()) case.case.telemetry in
  let driver =
    match (case.case.telemetry, otlp) with
    | Some telemetry, Some otlp ->
        Driver.start
          ~env:
            (("OTEL_EXPORTER_OTLP_ENDPOINT", otlp.endpoint)
            ::
            (match telemetry with
            | Conformance.Recorded -> []
            | Conformance.Dropped -> [ ("OTEL_TRACES_SAMPLER", "always_off") ])
            )
          command
    | _ -> Driver.start command
  in
  let subject = "client-" ^ Fresh.uuid () in
  (* The participant is every other party there is: it answers as a service
     and reports a job's progress as a worker, so it holds the role of
     each. *)
  let participant_roles =
    [ Protocol.service_role (); Protocol.worker_role () ]
  in
  let participant_token, participant_did =
    World.agent world ~roles:participant_roles
      ("conformance-participant-" ^ Fresh.uuid ())
  in
  let run =
    {
      layer;
      telemetry = case.case.telemetry;
      world;
      proxy;
      driver;
      bindings = Bindings.create ();
      codes = vocabulary ();
      problems = Dynarray.create ();
      participant_token;
      participant_client = Fresh.uuid ();
      client = World.person_did world subject;
      wire_cursor = 0;
      fetch_cursor = 0;
      emission_cursor = Hashtbl.create 8;
      state_cursor = 0;
      failure_cursor = 0;
      frame_cursor = Hashtbl.create 8;
      reports = { claimed = 0; refused = 0; signalled = 0; stalled = 0 };
      pending = [];
      named = Hashtbl.create 8;
      listening = Dynarray.create ();
      handed_over = Dynarray.create ();
      handed_traceless = Dynarray.create ();
      recv_traced = Dynarray.create ();
      elsewhere = Dynarray.create ();
      emitting = None;
    }
  in
  let start : Start.t =
    { world; layer; subject; participant_did; participant_roles }
  in
  List.iter
    (fun (name, value) -> Bindings.bind run.bindings name (value start))
    Start.given;
  let steps = case.case.steps in
  let step_json at =
    match member "steps" case.json with
    | Some (`List written) -> (
        match List.nth_opt written at with Some s -> json s | None -> "")
    | _ -> ""
  in
  let at = ref 0 in
  let ending () =
    ignore (Driver.stop driver : int option);
    Client_proxy.close proxy;
    Option.iter Otlp.close otlp;
    (* A case that fails between switching the Archivist and switching it
       back must not fail the next. *)
    world.archivist.mode.replay_fails <- false
  in
  Fun.protect ~finally:ending @@ fun () ->
  match
    List.iteri
      (fun index s ->
        at := index;
        step run s)
      steps;
    at := List.length steps;
    settle run;
    (match Driver.stop driver with
    | Some 0 -> ()
    | Some code -> failf "the driver exited with code %d" code
    | None -> failwith "a signal ended the driver");
    finish run;
    Option.iter
      (fun otlp ->
        at := List.length steps + 1;
        (* A worker reaches the bus and nothing else, so it is held to the
           bus's rows. *)
        let transport : Protocol.Sdk_rows.transport option =
          if layer = Worker then Some Bus else None
        in
        (match
           match case.case.telemetry with
           | Some Conformance.Dropped ->
               Telemetry.dropped_by_the_sdk ?transport otlp
           | Some Conformance.Recorded | None ->
               Telemetry.outside_the_sdk_table ?transport otlp
         with
        | [] -> ()
        | outside -> failf "the client exported %s" (String.concat "; " outside));
        received_in_recv_spans run otlp)
      otlp;
    match if layer = Worker then traces run otlp else [] with
    | [] -> ()
    | against ->
        failf
          "each job a worker runs has a trace of its own, and this worker %s"
          (String.concat "; " against)
  with
  | () -> ()
  | exception Failure why ->
      let where =
        if !at < List.length steps then
          Printf.sprintf "step %d %s" (!at + 1) (step_json !at)
        else if !at = List.length steps then "the end of the case"
        else "what it exported"
      in
      failf "%s, at %s: %s\n%s" case.name where why (account run)
  | exception Run.Timed_out why ->
      let where =
        if !at < List.length steps then
          Printf.sprintf "step %d %s" (!at + 1) (step_json !at)
        else "the end of the case"
      in
      failf "%s, at %s: %s\n%s" case.name where why (account run)

(* Every case of the corpus's [layer], as definitions/ writes it. *)
let corpus layer =
  List.filter (fun (c : Corpus.case) -> c.layer = layer) Definitions.cases

(* Whether [case] runs on [plane]: one that names its planes runs on those
   alone. *)
let on_plane (case : Corpus.case) plane =
  match case.case.planes with
  | None -> true
  | Some planes ->
      List.exists
        (fun p ->
          Conformance.gateway_config_type_value p
          = Protocol.Service_rows.gateway_config_type_value plane)
        planes

let has needle text =
  let n = String.length needle in
  let rec at i =
    i + n <= String.length text && (String.sub text i n = needle || at (i + 1))
  in
  at 0

(* The tests of [corpus]: each case on each plane it runs on, under
   [title], against the driver [command] starts, on the world [make] makes
   for the plane. [exempt] says why a case is one the driver cannot be put
   through. *)
let tests ~make ~world ~close ?(exempt = []) title command corpus =
  List.concat_map
    (fun plane ->
      World.each_plane ~planes:[ plane ] ~make ~world ~close title
        (List.filter_map
           (fun (c : Corpus.case) ->
             if not (on_plane c plane) then None
             else
               match List.assoc_opt c.name exempt with
               | None ->
                   Some
                     (Case.case
                        (c.name ^ ": " ^ c.case.about)
                        (fun shared -> run_case (world shared) command c))
               | Some why ->
                   (* An exemption is held, not taken on trust: the driver
                      must say it cannot do what the case asks. One that can
                      is not exempt. *)
                   Some
                     (Case.case
                        (c.name ^ ": exempt, because " ^ why)
                        (fun shared ->
                          match run_case (world shared) command c with
                          | () ->
                              failf
                                "%s passed, so the driver is not exempt from it"
                                c.name
                          | exception Failure why
                            when has "the driver does not implement " why ->
                              ())))
           corpus))
    Protocol.Service_rows.gateway_config_type_all
