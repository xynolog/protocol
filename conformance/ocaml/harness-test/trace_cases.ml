(* The trace each frame a client delivers is held to
   (conformance/sdk/README.md, "What every case holds a client to"), judged
   without a gateway: a frame as the proxy saw it sent, as the driver says it
   delivered it, and the spans a client exported. *)

open Xynolog_conformance
module Case = Xynolog_protocol.Tables.Conformance_case

let traced = "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"

let frame trace =
  {
    Driver.payload = Some (`Assoc []);
    correlation_id = None;
    scope = None;
    trace =
      Option.map
        (fun parent -> `Assoc [ ("traceparent", `String parent) ])
        trace;
  }

let judged ?telemetry ~sent delivered =
  Sdk_case.delivered_traces telemetry "beckon:focus"
    [ frame delivered ]
    [ frame sent ]

let expect_findings count (findings, _) =
  if List.length findings <> count then
    failwith
      (Printf.sprintf "expected %d findings, got: [%s]" count
         (String.concat "; " findings))

let recv_span ?parent trace_id span_id : Otlp.span =
  {
    name = "bus.recv:beckon:focus";
    kind = 5;
    resource = [];
    attributes = [];
    trace_id;
    span_id;
    parent_span_id = parent;
  }

let untraced_in_none () =
  expect_findings 0 (judged ~sent:None None);
  expect_findings 1 (judged ~sent:None (Some traced));
  expect_findings 0 (judged ~telemetry:Case.Dropped ~sent:None None)

let dropped_ids_refused () =
  (* The ids of the span a sampler dropped, handed on unsampled. *)
  expect_findings 1
    (judged ~telemetry:Case.Dropped ~sent:None
       (Some "00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-00"))

let sent_trace_kept () =
  let child = "00-4bf92f3577b34da6a3ce929d0e0e4736-b7ad6b7169203331-01" in
  let other = "00-0af7651916cd43dd8448eb211c80319c-00f067aa0ba902b7-01" in
  expect_findings 0 (judged ~sent:(Some traced) (Some traced));
  expect_findings 0
    (judged ~telemetry:Case.Recorded ~sent:(Some traced) (Some child));
  expect_findings 1 (judged ~sent:(Some traced) (Some other));
  expect_findings 1 (judged ~telemetry:Case.Dropped ~sent:(Some traced) None)

let recorded_in_recv_span () =
  expect_findings 1 (judged ~telemetry:Case.Recorded ~sent:None None);
  expect_findings 1
    (judged ~telemetry:Case.Recorded ~sent:None
       (Some "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-00"));
  match judged ~telemetry:Case.Recorded ~sent:None (Some traced) with
  | [], [ owed ] ->
      let trace_id = "4bf92f3577b34da6a3ce929d0e0e4736" in
      let span_id = "00f067aa0ba902b7" in
      if not (Sdk_case.in_recv_span [ recv_span trace_id span_id ] owed) then
        failwith "the bus.recv span the frame was delivered in did not hold it";
      if
        Sdk_case.in_recv_span
          [ recv_span ~parent:"b7ad6b7169203331" trace_id span_id ]
          owed
      then failwith "a bus.recv span with a parent held a frame sent in none";
      if Sdk_case.in_recv_span [ recv_span trace_id "b7ad6b7169203331" ] owed
      then failwith "another bus.recv span of the trace held the frame"
  | findings, owed ->
      failwith
        (Printf.sprintf "expected one frame owed a bus.recv span, got %d (%s)"
           (List.length owed)
           (String.concat "; " findings))

let tests =
  [
    Testo.create ~category:[ "delivered trace" ]
      "holds a frame sent in no trace to none where nothing records it"
      untraced_in_none;
    Testo.create ~category:[ "delivered trace" ]
      "refuses the ids of a span the sampler dropped" dropped_ids_refused;
    Testo.create ~category:[ "delivered trace" ]
      "holds a frame sent in a trace to that trace" sent_trace_kept;
    Testo.create ~category:[ "delivered trace" ]
      "holds a frame sent in no trace, where the tracer records, to the \
       bus.recv span it exported with no parent"
      recorded_in_recv_span;
  ]
