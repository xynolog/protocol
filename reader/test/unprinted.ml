(* unprinted.exe ROOT: each JSON file of ROOT's specs/src, and each case of its
   conformance corpus, is as the printer writes what the reader read of it.
   A copy with one file whose value is the same and whose members' order or
   spelling is not the printer's is refused at that file, and at no other;
   so is a copy without a file the printer writes; written by the printer,
   it is refused nowhere. Two values written to one file are refused at
   it. *)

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
      prerr_endline "usage: unprinted.exe ROOT";
      exit 2

let read root =
  match
    (Spec.load (Filename.concat root Repository.specs), Corpus.all ~root)
  with
  | Ok spec, Ok cases -> (spec, cases)
  | Error errors, _ | _, Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let refused_at root =
  let spec, cases = read root in
  List.map
    (fun (error : Decode.error) -> error.file)
    (Print.unprinted ~root spec cases)

let rec copy source target =
  if Sys.is_directory source then (
    Sys.mkdir target 0o755;
    Array.iter
      (fun name ->
        copy (Filename.concat source name) (Filename.concat target name))
      (Sys.readdir source))
  else
    Out_channel.with_open_bin target (fun out ->
        Out_channel.output_string out
          (In_channel.with_open_bin source In_channel.input_all))

let () =
  match refused_at root with
  | [] -> ()
  | files ->
      List.iter prerr_endline files;
      fail "%d files are not as the printer writes them" (List.length files)

(* A copy of ROOT's Protocol with [file]'s value written by [spell]. *)
let copied_with file spell =
  let copied = Filename.temp_dir "unprinted" "" in
  List.iter
    (fun directory ->
      Sys.mkdir (Filename.concat copied directory) 0o755;
      List.iter
        (fun area ->
          copy
            (Filename.concat (Filename.concat root directory) area)
            (Filename.concat (Filename.concat copied directory) area))
        (if directory = "specs" then [ "src" ] else [ "sdk"; "worker" ]))
    [ "specs"; "conformance" ];
  let path = Filename.concat copied file in
  let text =
    spell
      (Yojson.Safe.from_string
         (In_channel.with_open_bin path In_channel.input_all))
  in
  Out_channel.with_open_bin path (fun out -> Out_channel.output_string out text);
  copied

let refused ~why file spell =
  match refused_at (copied_with file spell) with
  | [ refused ] when refused = file -> ()
  | files ->
      fail "A copy that %s was refused at [%s], not at %s alone" why
        (String.concat "; " files) file

let canonical json =
  match Repository.canonical json with
  | Ok text -> text
  | Error what -> failwith what

(* [text] with each character outside the Basic Multilingual Plane written as
   JSON's escape of its UTF-16 surrogates: the same value, spelled in ASCII. *)
let escape_astral text =
  let out = Buffer.create (String.length text) in
  let rec from i =
    if i < String.length text then (
      let decoded = String.get_utf_8_uchar text i in
      let length = Uchar.utf_decode_length decoded in
      let code = Uchar.to_int (Uchar.utf_decode_uchar decoded) in
      if code > 0xFFFF then
        let v = code - 0x10000 in
        Printf.bprintf out "\\u%04x\\u%04x"
          (0xD800 lor (v lsr 10))
          (0xDC00 lor (v land 0x3FF))
      else Buffer.add_string out (String.sub text i length);
      from (i + length))
  in
  from 0;
  Buffer.contents out

let () =
  refused ~why:"writes a schema's keywords in another order"
    "specs/src/components/schemas/JobId.json" (function
    | `Assoc members -> canonical (`Assoc (List.rev members))
    | _ -> failwith "JobId.json holds no object");
  refused ~why:"spells a counting table's astral characters in ASCII"
    "specs/src/text/offset-cases.json" (fun json ->
      escape_astral (canonical json));
  refused ~why:"writes a corpus case on one line"
    "conformance/sdk/wire/emit-uncounted.json" (fun json ->
      Yojson.Safe.to_string json ^ "\n");
  refused ~why:"writes a corpus case's members in another order"
    "conformance/sdk/wire/emit-uncounted.json" (function
    | `Assoc members -> canonical (`Assoc (List.rev members))
    | _ -> failwith "emit-uncounted.json holds no object")

let () =
  let file = "specs/src/components/schemas/JobId.json" in
  let copied = copied_with file canonical in
  Sys.remove (Filename.concat copied file);
  let spec, cases = read root in
  match Print.unprinted ~root:copied spec cases with
  | [ { file = refused; message; _ } ]
    when refused = file
         && message
            = "the printer writes this file, and Protocol has none (make \
               generate writes it)" ->
      ()
  | errors ->
      fail "A copy without %s was refused with [%s]" file
        (String.concat "; " (List.map Decode.error_to_string errors))

let () =
  let spec, cases = read root in
  let twice = List.hd cases in
  let file = Corpus.file twice in
  match Print.texts spec (cases @ [ twice ]) with
  | Error [ { file = refused; message; _ } ]
    when refused = file && message = "is the file of two values" ->
      ()
  | Error errors ->
      fail "Two cases written to %s were refused with [%s]" file
        (String.concat "; " (List.map Decode.error_to_string errors))
  | Ok _ -> fail "Two cases written to %s were printed" file

let () =
  let copied =
    copied_with "conformance/sdk/wire/emit-uncounted.json" (fun json ->
        Yojson.Safe.to_string json ^ "\n")
  in
  let spec, cases = read copied in
  match Print.write ~root:copied spec cases with
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      fail "A copy could not be written"
  | Ok _ -> (
      match refused_at copied with
      | [] -> ()
      | files ->
          fail "A copy, written by the printer, was refused at [%s]"
            (String.concat "; " files))

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
