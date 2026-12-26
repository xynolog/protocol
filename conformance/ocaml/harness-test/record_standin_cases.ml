(* The record a dispatcher's suite plays, held to what the spec says of one:
   each event it tells of is a stored event, and each read of it is answered
   with what its operation's reply carries. *)

open Xynolog_conformance
open Expect

let creator = "did:web:record.example:users:owner"

let holds what refusals =
  if refusals <> [] then failwith (what ^ ": " ^ String.concat "; " refusals)

let events () =
  let record = Record_standin.make () in
  let put ?made_by ?copied_from id =
    Record_standin.put record ?made_by ?copied_from ~creator id
  in
  let pdf, uploaded = put "res-uploaded" in
  let _, made = put "res-made" ~made_by:(Fresh.job_id ()) in
  let _, copied = put "res-copied" ~copied_from:"res-uploaded" in
  let told =
    [
      ("yield:created", uploaded);
      ("yield:created", made);
      ("yield:cloned", copied);
      ("yield:representation-added", Record_standin.text_added pdf);
      ("yield:updated", Record_standin.updated pdf (Record_standin.sha256 "b"));
      ("mark:archived", Record_standin.archived pdf);
      ("mark:unarchived", Record_standin.unarchived pdf);
      ("mark:added", Record_standin.annotated pdf 10);
    ]
  in
  List.iter
    (fun (type_, event) ->
      check
        ("the event is a " ^ type_)
        (Protocol.at event [ "type" ] = Some (`String type_));
      holds type_ (Record_standin.refusals event))
    told

let reads () =
  let record = Record_standin.make () in
  let pdf, _ = Record_standin.put record ~creator "res-read" in
  let asked channel payload =
    let frame : Bus_stream.frame =
      { channel; payload = `Assoc payload; correlation_id = None; scope = None }
    in
    match Record_standin.answer record frame with
    | None -> failwith (channel ^ " is not answered")
    | Some (reply, payload) ->
        holds channel (Option.to_list (Protocol.against_channel reply payload));
        (reply, payload)
  in
  let resource = ("resourceId", `String pdf.id) in
  let read_each () =
    List.iter
      (fun (channel, payload) ->
        check
          (channel ^ " is answered with its result")
          (fst (asked channel payload) = (Protocol.operation_for channel).result))
      Record_standin.
        [
          (resource_read, [ resource ]);
          (resources_read, [ ("archived", `Bool false); ("limit", `Int 200) ]);
          (events_read, [ resource ]);
        ]
  in
  read_each ();
  ignore (Record_standin.text_added pdf : Yojson.Safe.t);
  read_each ();
  List.iter
    (fun channel ->
      check
        (channel ^ " of a resource it does not have fails")
        (fst (asked channel [ ("resourceId", `String "res-none") ])
        = (Protocol.operation_for channel).failure))
    Record_standin.[ resource_read; events_read ]

(* A log the bus cannot carry is not answered whole, and is by what is wanted of
   it. *)
let large_log () =
  let record = Record_standin.make () in
  let pdf, _ = Record_standin.put record ~creator "res-annotated" in
  Record_standin.annotated_beyond_a_message pdf;
  let operation = Protocol.operation_for Record_standin.events_read in
  let reply filters =
    let payload = `Assoc (("resourceId", `String pdf.id) :: filters) in
    let frame : Bus_stream.frame =
      {
        channel = Record_standin.events_read;
        payload;
        correlation_id = None;
        scope = None;
      }
    in
    let channel, payload = Option.get (Record_standin.answer record frame) in
    holds channel (Option.to_list (Protocol.against_channel channel payload));
    channel
  in
  List.iter
    (fun (what, filters, expected) -> check what (reply filters = expected))
    [
      ("whole, it is not sent", [], operation.failure);
      ("its first event is", [ ("limit", `Int 1) ], operation.result);
      ( "those of a type are",
        [ ("type", `String "yield:created") ],
        operation.result );
    ]

(* A resource shows the text of its present bytes alone, and keeps the others:
   one it had is shown again once its bytes are back. *)
let texts () =
  let pdf, _ =
    Record_standin.put (Record_standin.make ()) ~creator "res-texts"
  in
  let first = pdf.display.checksum and second = Record_standin.sha256 "b" in
  let shows what expected =
    check what
      (List.filter_map
         (fun representation ->
           Option.map Yojson.Safe.Util.to_string
             (Protocol.at representation [ "contentChecksum" ]))
         (Yojson.Safe.Util.to_list
            (Option.get
               (Protocol.at
                  (Record_standin.descriptor pdf)
                  [ "representations" ])))
      = expected)
  in
  let has event = holds "the event" (Record_standin.refusals event) in
  shows "it has none at first" [];
  has (Record_standin.updated pdf second);
  has (Record_standin.text_added ~checksum:first pdf);
  shows "a text of the bytes before is not shown" [];
  has (Record_standin.text_added pdf);
  shows "the text of its bytes is" [ second ];
  has (Record_standin.updated pdf first);
  shows "the other is once its bytes are back" [ first ]

let tests =
  List.map
    (fun (name, case) ->
      Testo.create ~category:[ "the record a dispatcher reads" ] name case)
    [
      ("tells of events the record could hold", events);
      ("answers each read as its operation does", reads);
      ("answers no read that is larger than a message", large_log);
      ("shows the text of a resource's present bytes alone", texts);
    ]
