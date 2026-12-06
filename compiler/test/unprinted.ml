(* unprinted.exe ROOT: each JSON file of ROOT's specs/src, each OpenAPI
   document's bundle in its specs/, and each case of its conformance corpus,
   is as the printer writes it of definitions/. A copy
   with one file whose value is the same and whose members' order or
   spelling is not the printer's is refused at that file, and at no other;
   so is a copy without a file the printer writes; written by the printer,
   even with whole directories gone, it is refused nowhere. Two values
   written to one file are refused at it. A copy that holds a JSON file the
   model places nowhere, in specs/src or a corpus directory, is refused at
   it (Spec.layout, Corpus.layout). So is a copy with a fixture the
   extraction table does not name, or without one it names, and one with a
   fixture, or a directory the model places nothing in, not named in kebab
   case; a directory the model places a file in is the model's to refuse,
   and the files' layout leaves it. *)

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

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let cases = Definitions.cases

let refused_at root =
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

(* A copy of ROOT's Protocol: its specs/src, its bundles and its corpus. *)
let copied () =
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
  List.iter
    (fun (_, bundled) ->
      copy (Filename.concat root bundled) (Filename.concat copied bundled))
    Bundle.documents;
  copied

(* A copy of ROOT's Protocol with [file]'s value written by [spell]. *)
let copied_with file spell =
  let copied = copied () in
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
  refused ~why:"writes a bundle on one line" "specs/openapi.json" (fun json ->
      Yojson.Safe.to_string json ^ "\n");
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

let rec removed path =
  if Sys.is_directory path then (
    Array.iter
      (fun name -> removed (Filename.concat path name))
      (Sys.readdir path);
    Sys.rmdir path)
  else Sys.remove path

let () =
  let copied =
    copied_with "conformance/sdk/wire/emit-uncounted.json" (fun json ->
        Yojson.Safe.to_string json ^ "\n")
  in
  List.iter
    (fun directory -> removed (Filename.concat copied directory))
    [ "specs/src/retry"; "conformance/sdk/live" ];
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

(* A copy with [change] made to its files, refused by [layout] with
   [expected], among the refusals it gives. *)
let laid_out ~why change layout expected =
  let copied = copied () in
  change copied;
  let found = List.map Decode.error_to_string (layout copied) in
  if not (List.mem expected found) then
    fail "A copy that %s was not refused with:\n  %s\nbut with [%s]" why
      expected (String.concat "; " found)

let written file text copied =
  Out_channel.with_open_bin (Filename.concat copied file) (fun out ->
      Out_channel.output_string out text)

let () =
  let specs copied =
    Spec.layout ~root:(Filename.concat copied Repository.specs) spec
  in
  laid_out ~why:"holds a JSON file in specs/src the model places nowhere"
    (written "specs/src/retry/stray.json" "{}\n")
    specs "retry/stray.json: /: a file the model does not know";
  laid_out ~why:"holds a README.md in specs/src"
    (written "specs/src/retry/README.md" "# retry\n")
    specs "retry/README.md: /: a file the model does not know";
  laid_out ~why:"holds a fixture the model does not name"
    (written "specs/src/smelter/fixtures/stray.pdf" "")
    specs "smelter/fixtures/stray.pdf: /: a file the model does not know";
  laid_out ~why:"lacks a fixture held beside the table"
    (fun copied ->
      Sys.remove
        (Filename.concat copied "specs/src/smelter/fixtures/encrypted.pdf"))
    specs
    "smelter/extraction-cases.json: /heldBeside/encrypted: names the fixture \
     smelter/fixtures/encrypted.pdf, which Protocol does not have";
  laid_out ~why:"names a fixture's file not in kebab case"
    (written "specs/src/smelter/fixtures/Stray.pdf" "")
    specs
    "smelter/fixtures/Stray.pdf: /: is named Stray, and a file that names no \
     component is named in kebab case";
  laid_out
    ~why:"has a directory the model places nothing in not named in kebab case"
    (fun copied ->
      Sys.mkdir
        (Filename.concat copied "specs/src/smelter/fixtures/Stray_Dir")
        0o755;
      written "specs/src/smelter/fixtures/Stray_Dir/stray.pdf" "" copied)
    specs
    "smelter/fixtures/Stray_Dir: /: is a directory named Stray_Dir, and a \
     directory's name is in kebab case";
  laid_out ~why:"holds a JSON file in a corpus directory no case is placed at"
    (written "conformance/sdk/wire/stray-case.json" "{}\n")
    (fun copied -> Corpus.layout ~root:copied cases)
    "conformance/sdk/wire/stray-case.json: /: a file the model does not know"

(* The model, with librarian/elements' schemas placed under
   librarian/Elements, and a copy that holds them there: the model refuses
   that directory's name, and the files' layout refuses nothing. *)
let () =
  let from = "librarian/elements" and onto = "librarian/Elements" in
  let moved =
    {
      spec with
      schemas =
        List.map
          (fun (file, schema) ->
            if Filename.dirname file = from then
              (Filename.concat onto (Filename.basename file), schema)
            else (file, schema))
          spec.schemas;
    }
  in
  let copied = copied () in
  let source = Filename.concat copied "specs/src" in
  Sys.rename (Filename.concat source from) (Filename.concat source onto);
  match Spec.layout ~root:source moved with
  | [] -> ()
  | errors ->
      fail
        "A copy whose directory the model places files in was laid out as [%s]"
        (String.concat "; " (List.map Decode.error_to_string errors))

(* The model, with a fixture a case names held beside the table as well: the
   table is refused there, and nothing else is laid out. *)
let () =
  let extraction = spec.tables.smelter_extraction_cases in
  let also_cased =
    {
      spec with
      tables =
        {
          spec.tables with
          smelter_extraction_cases =
            {
              extraction with
              held_beside =
                { extraction.held_beside with encrypted = "form.pdf" };
            };
        };
    }
  in
  match
    List.map Decode.error_to_string
      (Spec.layout ~root:(Filename.concat (copied ()) "specs/src") also_cased)
  with
  | [
   "smelter/extraction-cases.json: /heldBeside/encrypted: names the fixture \
    form.pdf, which a case names, and no case names a fixture held beside the \
    table";
  ] ->
      ()
  | found ->
      fail "A table holding a cased fixture beside it was laid out as [%s]"
        (String.concat "; " found)

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
