(* checkout.exe ROOT: what check holds of a checkout beside the model. The
   directory of the fixtures, beside the extraction table's module, holds
   what the table names (Spec.fixtures): a copy of ROOT's with a fixture the
   table does not name, without one it names, with one not named in kebab
   case or with a directory in it is refused, and so is a table that names
   another directory. A root whose Markdown links a file the printer writes,
   or a directory every file of which it writes, is refused at that link,
   naming the module, as one that links what the root does not have is, but
   in another repository's checkout (Links). And a root is refused where a
   file writes the name of a knowledge base's folder, but the layout's module,
   which writes it once (Folder_rules). *)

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
      prerr_endline "usage: checkout.exe ROOT";
      exit 2

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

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

(* [path], made a directory, and each directory it is in that is not. *)
let rec made path =
  if not (Sys.file_exists path) then (
    made (Filename.dirname path);
    Sys.mkdir path 0o755)

(* A root that holds a copy of ROOT's directory of the fixtures alone. *)
let copied () =
  let copied = Filename.temp_dir "checkout" "" in
  let fixtures = spec.tables.worker_extraction_cases.fixtures in
  made (Filename.dirname (Filename.concat copied fixtures));
  copy (Filename.concat root fixtures) (Filename.concat copied fixtures);
  copied

let kept copied = Spec.fixtures ~root:copied ~modules:Definitions.modules spec

(* A copy with [change] made to its fixtures, refused with [expected], among
   the refusals it gives. *)
let laid_out ~why change expected =
  let copied = copied () in
  change copied;
  let found = List.map Decode.error_to_string (kept copied) in
  if not (List.mem expected found) then
    fail "A copy that %s was not refused with:\n  %s\nbut with [%s]" why
      expected (String.concat "; " found)

let written file text copied =
  Out_channel.with_open_bin (Filename.concat copied file) (fun out ->
      Out_channel.output_string out text)

let () =
  (match kept (copied ()) with
  | [] -> ()
  | errors ->
      fail "A copy of ROOT's fixtures was refused with [%s]"
        (String.concat "; " (List.map Decode.error_to_string errors)));
  laid_out ~why:"holds a fixture the extraction table does not name"
    (written "definitions/tables/worker/fixtures/stray.pdf" "")
    "definitions/tables/worker/fixtures/stray.pdf: /: a file the model does \
     not know";
  laid_out ~why:"lacks a fixture held beside the table"
    (fun copied ->
      Sys.remove
        (Filename.concat copied
           "definitions/tables/worker/fixtures/encrypted.pdf"))
    "worker/extraction-cases.json: /heldBeside/encrypted: names the fixture \
     definitions/tables/worker/fixtures/encrypted.pdf, which Protocol does not \
     have";
  laid_out ~why:"holds a fixture not named in kebab case"
    (written "definitions/tables/worker/fixtures/Stray.pdf" "")
    "definitions/tables/worker/fixtures/Stray.pdf: /: is named Stray, and a \
     fixture is named in kebab case";
  laid_out ~why:"holds a directory among the fixtures"
    (fun copied ->
      made (Filename.concat copied "definitions/tables/worker/fixtures/held");
      written "definitions/tables/worker/fixtures/held/form.pdf" "" copied)
    "definitions/tables/worker/fixtures/held: /: is a directory, and the \
     directory of the fixtures holds files alone"

(* The model, with the extraction table changed by [change]: the directory of
   the fixtures is refused with [expected] alone. *)
let tabled ~why change expected =
  let extraction = spec.tables.worker_extraction_cases in
  let changed =
    {
      spec with
      tables = { spec.tables with worker_extraction_cases = change extraction };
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
    "worker/extraction-cases.json: /heldBeside/encrypted: names the fixture \
     form.pdf, which a case names, and no case names a fixture held beside the \
     table";
  tabled ~why:"names the fixtures' directory in specs/src"
    (fun extraction ->
      { extraction with fixtures = "specs/src/worker/fixtures" })
    "worker/extraction-cases.json: /fixtures: names specs/src/worker/fixtures, \
     and the fixtures are kept beside the table's module, in \
     definitions/tables/worker/fixtures"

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
         [fixture](../definitions/tables/worker/fixtures/a.pdf)\n\
         [printed](../specs/) \
         [web](https://example.org/specs/src/errors/codes.json)\n\
         [anchor](#x) [itself](X.md#y)\n\
         ```\n\
         [codes](../specs/src/errors/codes.json)\n\
         ```\n" );
      ("definitions/tables/errors/codes.ml", "");
      ("definitions/tables/worker/fixtures/a.pdf", "");
      ("specs/README.md", "");
      ("specs/src/errors/codes.json", "{}\n");
    ]
    []

let layout = spec.tables.archivist_layout
let owner = List.assoc Folder_rules.table Definitions.modules

let named ~why files expected =
  match
    List.map Decode.error_to_string
      (Folder_rules.refusals ~root:(rooted files) ~modules:Definitions.modules
         layout)
  with
  | found when found = expected -> ()
  | found ->
      fail "A root where %s was refused with [%s], not [%s]" why
        (String.concat "; " found)
        (String.concat "; " expected)

let () =
  let folder = layout.folder in
  let once = (owner, Printf.sprintf "let folder = %S\n" folder) in
  let elsewhere file =
    Printf.sprintf
      "%s: /: writes the name of a knowledge base's folder, %S, or is under \
       it, and the name is written in %s alone"
      file folder owner
  in
  named ~why:"the layout's module alone writes the folder's name" [ once ] [];
  let under = Printf.sprintf "conformance/ocaml/x/%s/config.yaml" folder in
  named ~why:"other files write the folder's name, or are under it"
    [
      once;
      (".github/workflows/ci.yml", Printf.sprintf "run: ls kb/%s/\n" folder);
      (under, "project: {}\n");
      ("conformance/ocaml/x.ml", Printf.sprintf "let kb = root // %S\n" folder);
      ("contract/X.md", Printf.sprintf "The tree's `%s/`.\n" folder);
      ("drafts/x.md", folder ^ "\u{2014}the folder\n");
      ("scripts/x.sh", "ls " ^ folder);
    ]
    (List.map elsewhere
       [
         ".github/workflows/ci.yml";
         under;
         "conformance/ocaml/x.ml";
         "contract/X.md";
         "drafts/x.md";
         "scripts/x.sh";
       ]);
  named ~why:"a file writes longer names, and the printer the layout"
    [
      once;
      ( "contract/X.md",
        Printf.sprintf "`a%s`, `%slog` and `%s-notes`\n" folder folder folder );
      (Folder_rules.table, Printf.sprintf "{ \"folder\": %S }\n" folder);
    ]
    [];
  named ~why:"the layout's module writes the folder's name twice"
    [ (owner, Printf.sprintf "let folder = %S and again = %S\n" folder folder) ]
    [
      Printf.sprintf
        "%s: /: writes the name of a knowledge base's folder, %S, 2 times, and \
         not once"
        owner folder;
    ]

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
