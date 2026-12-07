(* unprinted.exe ROOT: each JSON file of ROOT's specs/src, each OpenAPI
   document's bundle in its specs/, and each case of its conformance corpus,
   is as the printer writes it of definitions/. A copy
   with one file whose value is the same and whose members' order or
   spelling is not the printer's is refused at that file, and at no other;
   so is a copy without a file the printer writes; written by the printer,
   even with whole directories gone, it is refused nowhere. Two values
   written to one file are refused at it. A copy that holds a file the
   model places nowhere, in specs/src (a fixture among them) or a corpus
   directory, is refused at it (Spec.layout, Corpus.layout), and so is one
   with a file, or a directory the model places nothing in, not named in
   kebab case; a directory the model places a file in is the model's to
   refuse, and the files' layout leaves it. The directory of the fixtures,
   beside the extraction table's module, holds what the table names
   (Spec.fixtures): a copy with a fixture the table does not name, without
   one it names, with one not named in kebab case or with a directory in it
   is refused, and so is a table that names another directory. Each file
   the printer writes is written of one module definitions/' index lists,
   and a root whose Markdown links one, or a directory every file of which
   the printer writes, is refused at that link, naming the module, as one
   that links what the root does not have is, but in another repository's
   checkout (Links). *)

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

(* [path], made a directory, and each directory it is in that is not. *)
let rec made path =
  if not (Sys.file_exists path) then (
    made (Filename.dirname path);
    Sys.mkdir path 0o755)

(* A copy of ROOT's Protocol: its specs/src, its bundles, its corpus and the
   directory of the fixtures. *)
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
  let fixtures = spec.tables.smelter_extraction_cases.fixtures in
  made (Filename.dirname (Filename.concat copied fixtures));
  copy (Filename.concat root fixtures) (Filename.concat copied fixtures);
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
  laid_out ~why:"holds in specs/src a fixture the extraction table names"
    (fun copied ->
      made (Filename.concat copied "specs/src/smelter/fixtures");
      written "specs/src/smelter/fixtures/form.pdf" "" copied)
    specs "smelter/fixtures/form.pdf: /: a file the model does not know";
  laid_out ~why:"names a file in specs/src not in kebab case"
    (written "specs/src/retry/Stray.json" "{}\n")
    specs
    "retry/Stray.json: /: is named Stray, and a file that names no component \
     is named in kebab case";
  laid_out
    ~why:"has a directory the model places nothing in not named in kebab case"
    (fun copied ->
      Sys.mkdir (Filename.concat copied "specs/src/retry/Stray_Dir") 0o755;
      written "specs/src/retry/Stray_Dir/stray.json" "{}\n" copied)
    specs
    "retry/Stray_Dir: /: is a directory named Stray_Dir, and a directory's \
     name is in kebab case";
  laid_out ~why:"holds a JSON file in a corpus directory no case is placed at"
    (written "conformance/sdk/wire/stray-case.json" "{}\n")
    (fun copied -> Corpus.layout ~root:copied cases)
    "conformance/sdk/wire/stray-case.json: /: a file the model does not know"

let () =
  let kept copied =
    Spec.fixtures ~root:copied ~modules:Definitions.modules spec
  in
  laid_out ~why:"holds a fixture the extraction table does not name"
    (written "definitions/tables/smelter/fixtures/stray.pdf" "")
    kept
    "definitions/tables/smelter/fixtures/stray.pdf: /: a file the model does \
     not know";
  laid_out ~why:"lacks a fixture held beside the table"
    (fun copied ->
      Sys.remove
        (Filename.concat copied
           "definitions/tables/smelter/fixtures/encrypted.pdf"))
    kept
    "smelter/extraction-cases.json: /heldBeside/encrypted: names the fixture \
     definitions/tables/smelter/fixtures/encrypted.pdf, which Protocol does \
     not have";
  laid_out ~why:"holds a fixture not named in kebab case"
    (written "definitions/tables/smelter/fixtures/Stray.pdf" "")
    kept
    "definitions/tables/smelter/fixtures/Stray.pdf: /: is named Stray, and a \
     fixture is named in kebab case";
  laid_out ~why:"holds a directory among the fixtures"
    (fun copied ->
      made (Filename.concat copied "definitions/tables/smelter/fixtures/held");
      written "definitions/tables/smelter/fixtures/held/form.pdf" "" copied)
    kept
    "definitions/tables/smelter/fixtures/held: /: is a directory, and the \
     directory of the fixtures holds files alone"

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

(* The model, with the extraction table changed by [change]: the directory of
   the fixtures is refused with [expected] alone. *)
let tabled ~why change expected =
  let extraction = spec.tables.smelter_extraction_cases in
  let changed =
    {
      spec with
      tables = { spec.tables with smelter_extraction_cases = change extraction };
    }
  in
  match
    List.map Decode.error_to_string
      (Spec.fixtures ~root:(copied ()) ~modules:Definitions.modules changed)
  with
  | found when found = [ expected ] -> ()
  | found ->
      fail "A table that %s was refused with [%s], not [%s]" why
        (String.concat "; " found) expected

let () =
  tabled ~why:"holds a cased fixture beside it"
    (fun extraction ->
      {
        extraction with
        held_beside = { extraction.held_beside with encrypted = "form.pdf" };
      })
    "smelter/extraction-cases.json: /heldBeside/encrypted: names the fixture \
     form.pdf, which a case names, and no case names a fixture held beside the \
     table";
  tabled ~why:"names the fixtures' directory in specs/src"
    (fun extraction ->
      { extraction with fixtures = "specs/src/smelter/fixtures" })
    "smelter/extraction-cases.json: /fixtures: names \
     specs/src/smelter/fixtures, and the fixtures are kept beside the table's \
     module, in definitions/tables/smelter/fixtures"

(* Each file the printer writes is written of one module the index lists,
   and each module the index lists writes a file the printer writes. *)
let () =
  match Print.texts spec cases with
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      fail "Protocol could not be printed"
  | Ok texts ->
      let printed = List.map fst texts
      and written = List.map fst Definitions.modules in
      let missing from files =
        List.filter (fun file -> not (List.mem file from)) files
      in
      let twice =
        List.filter
          (fun file -> List.length (List.filter (( = ) file) written) > 1)
          written
      in
      List.iter
        (fun file -> fail "%s is written of no module the index lists" file)
        (missing written printed);
      List.iter
        (fun file -> fail "%s, which a module writes, is not printed" file)
        (missing printed written);
      List.iter
        (fun file -> fail "%s is written of two modules" file)
        (List.sort_uniq compare twice)

(* A root that holds [files] alone, each a path from it and its text. *)
let rooted files =
  let root = Filename.temp_dir "links" "" in
  List.iter
    (fun (file, text) ->
      let path = Filename.concat root file in
      made (Filename.dirname path);
      Out_channel.with_open_bin path (fun out ->
          Out_channel.output_string out text))
    files;
  root

let linked ~why files expected =
  match
    List.map Decode.error_to_string
      (Links.refusals ~root:(rooted files) Definitions.modules)
  with
  | found when found = expected -> ()
  | found ->
      fail "A root whose Markdown %s was refused with [%s], not [%s]" why
        (String.concat "; " found)
        (String.concat "; " expected)

let () =
  linked ~why:"links a table the printer writes"
    [
      ("contract/X.md", "# X\n\nThe [codes](../specs/src/errors/codes.json).\n");
    ]
    [
      "contract/X.md: /: line 3 links ../specs/src/errors/codes.json, which \
       the printer writes, and not its module \
       definitions/tables/errors/codes.ml";
    ];
  linked ~why:"links a schema by a reference definition"
    [ ("contract/X.md", "[data]: ../specs/src/control/ErrorData.json#x\n") ]
    [
      "contract/X.md: /: line 1 links ../specs/src/control/ErrorData.json#x, \
       which the printer writes, and not its module \
       definitions/schemas/control/error_data.ml";
    ];
  linked ~why:"links a bundle"
    [ ("README.md", "The [gateway](specs/openapi.json \"bundled\").\n") ]
    [
      "README.md: /: line 1 links specs/openapi.json, which the printer \
       writes, and not its module definitions/gateway/openapi.ml";
    ];
  linked ~why:"links a case of the corpus"
    [ ("conformance/sdk/README.md", "[outage](wire/outage.json)\n") ]
    [
      "conformance/sdk/README.md: /: line 1 links wire/outage.json, which the \
       printer writes, and not its module \
       definitions/corpus/sdk/wire/outage.ml";
    ];
  linked ~why:"links a directory every file of which the printer writes"
    [
      ("conformance/sdk/README.md", "[wire](wire/)\n");
      ("conformance/sdk/wire/outage.json", "{}\n");
    ]
    [
      "conformance/sdk/README.md: /: line 1 links wire/, every file of which \
       the printer writes, and not its modules' directory \
       definitions/corpus/sdk/wire";
    ];
  linked
    ~why:
      "is another repository's checkout's, linking what Protocol does not have"
    [
      ("build-tools/.git", "gitdir: elsewhere\n");
      ("build-tools/README.md", "[gone](gone.md)\n");
    ]
    [];
  linked ~why:"links what Protocol does not have"
    [ ("contract/X.md", "[gone](gone.md) and [out](../../out.md)\n") ]
    [
      "contract/X.md: /: line 1 links gone.md, which Protocol does not have";
      "contract/X.md: /: line 1 links ../../out.md, which Protocol does not \
       have";
    ];
  linked
    ~why:
      "links a module, what stays, a directory the printer writes some files \
       of, the web, an anchor and itself, and quotes a link in a fenced block"
    [
      ( "contract/X.md",
        "[codes](../definitions/tables/errors/codes.ml)\n\
         [specs](../specs/README.md) \
         [fixture](../definitions/tables/smelter/fixtures/a.pdf)\n\
         [printed](../specs/) \
         [web](https://example.org/specs/src/errors/codes.json)\n\
         [anchor](#x) [itself](X.md#y)\n\
         ```\n\
         [codes](../specs/src/errors/codes.json)\n\
         ```\n" );
      ("definitions/tables/errors/codes.ml", "");
      ("definitions/tables/smelter/fixtures/a.pdf", "");
      ("specs/README.md", "");
      ("specs/src/errors/codes.json", "{}\n");
    ]
    []

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
