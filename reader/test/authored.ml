(* authored.exe ROOT: Protocol written by hand with Author is the Protocol the
   reader reads of its files. Each fixture is a file of ROOT's specs/src, or a
   case of its corpus, written as a person would write it; lowered, it is at
   its file, and it is what the reader read there. A table's rows are typed by
   the models derived from the fixtures' own table schemas, as values, so they
   are what the reader read of the table when they print alike. *)

open Authored_schemas

let failures = ref 0

let fail fmt =
  Printf.ksprintf
    (fun message ->
      incr failures;
      prerr_endline message)
    fmt

let root =
  match Sys.argv with
  | [| _; root |] -> root
  | _ ->
      prerr_endline "usage: authored.exe ROOT";
      exit 2

let spec =
  match Spec.load (Filename.concat root Repository.specs) with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let read what entries (file, value) =
  match List.assoc_opt file entries with
  | None -> fail "%s: lowered there, and the reader read no %s there" file what
  | Some read when read = value -> ()
  | Some _ -> fail "%s: lowered, it is not the %s the reader read" file what

let () =
  List.iter
    (fun fixture -> read "JSON Schema" spec.schemas (Author.lower fixture))
    [
      Components.Schemas.Agent_person.v;
      Client.Types.Quoted_text.v;
      Client.Types.Text_span.v;
      Components.Schemas.Http_endpoint.v;
      Components.Schemas.Local_endpoint.v;
      Components.Schemas.Kb_endpoint.v;
      Components.Schemas.Error_response.v;
      Dispatcher.Dispatcher_health.v;
      Case_table.v;
      Principals.Principals_kind_cases.v;
      Gateway.Gateway_media_token.v;
    ];
  List.iter
    (fun fixture -> read "parameter" spec.parameters (Author.lower fixture))
    [ Components.Parameters.Traceparent.v; Components.Parameters.Tracestate.v ];
  read "response" spec.responses
    (Author.lower Components.Responses.Internal_error.v);
  read "path item" spec.path_items (Author.lower Paths.Get_open_api_document.v)

(* A table, lowered: at the reader's table's file, and printed as that table
   prints. *)
let table (file, printed) (read, read_printed) =
  if file <> read then fail "%s: lowered there, where %s belongs" file read
  else if printed <> read_printed then
    fail "%s: lowered, it does not print as the table the reader read" file

let () =
  table
    (let file, rows = Author.lower Authored_rows.Principals.Kind_cases.v in
     (file, Authored_tables.Principals_kind_cases.encode rows))
    ( "principals/kind-cases.json",
      Tables.Principals_kind_cases.encode spec.tables.principals_kind_cases );
  table
    (let file, rows = Author.lower Authored_rows.Gateway.Media_token.v in
     (file, Authored_tables.Gateway_media_token.encode rows))
    ( "gateway/media-token.json",
      Tables.Gateway_media_token.encode spec.tables.gateway_media_token )

let () =
  let file, case =
    Author.lower Authored_rows.Conformance.Sdk.Wire.Emit_uncounted.v
  in
  match Corpus.load ~root (Filename.dirname file) with
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      fail "%s: the reader refuses its directory" file
  | Ok cases -> (
      match
        List.find_opt (fun (read : Corpus.case) -> read.file = file) cases
      with
      | None -> fail "%s: lowered there, and the reader read no case there" file
      | Some read when read.case = case -> ()
      | Some _ -> fail "%s: lowered, it is not the case the reader read" file)

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
