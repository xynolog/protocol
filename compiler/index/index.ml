(* index.exe definitions DEFINITIONS: the text of definitions/'s index, from
   the modules of its libraries at DEFINITIONS. Each value is listed by its
   kind, as Spec.lower and the corpus take them, and each kind is told by the
   directory Places places its files in:
   - schemas/: every JSON Schema, as schemas/' own index lists them;
   - gateway/ and archivist/: each document's OpenAPI document, path items,
     parameters and responses, in their directories of specs/src, less
     archivist/;
   - tables/: each table, assembled into Tables.t by its model's name, so a
     table with no module, or a module of no table, does not compile;
   - corpus/: each case of the conformance corpus.
   A flat library's module is named by its file; a qualified library's by its
   directories, then its file. A module elsewhere is refused.

   index.exe schemas DEFINITIONS: the text of schemas/' own index, every JSON
   Schema, which derive.exe derives the tables' models from before any table
   is built. A library's index.ml, at its top, is the one index.exe writes of
   it, and no value. *)

let index, definitions =
  match Sys.argv with
  | [| _; ("definitions" | "schemas") as index; definitions |] ->
      (index, definitions)
  | _ ->
      prerr_endline "usage: index.exe (definitions | schemas) DEFINITIONS";
      exit 2

(* Every .ml file under [directory], as a path from it, in order. *)
let rec sources directory relative =
  Sys.readdir (Filename.concat directory relative)
  |> Array.to_list |> List.sort compare
  |> List.concat_map (fun name ->
      let path = if relative = "" then name else relative ^ "/" ^ name in
      if String.starts_with ~prefix:"." name then []
      else if Sys.is_directory (Filename.concat directory path) then
        sources directory path
      else if Filename.check_suffix name ".ml" then [ path ]
      else [])

let capitalized path =
  List.map String.capitalize_ascii
    (String.split_on_char '/' (Filename.remove_extension path))

(* [library]'s modules: each one's directory from the library's, and its path
   as the library names it. *)
let modules library ~flat =
  List.map
    (fun path ->
      let directory =
        match Filename.dirname path with "." -> "" | directory -> directory
      in
      let named =
        if flat then
          [
            String.capitalize_ascii
              (Filename.remove_extension (Filename.basename path));
          ]
        else capitalized path
      in
      (directory, String.concat "." named))
    (List.filter
       (fun path -> path <> "index.ml")
       (sources (Filename.concat definitions library) ""))

(* [named], a module of [library], as another library names it. *)
let qualified library named = "Definitions_" ^ library ^ "." ^ named
let refused = ref []

let refuse fmt =
  Printf.ksprintf (fun message -> refused := message :: !refused) fmt

(* The directory [place]'s file is in, from [within], each name in snake case,
   as its library's directory holds it. *)
let directory_of ~within place =
  let file = Places.file place in
  if not (String.starts_with ~prefix:within file) then
    invalid_arg (file ^ " is outside " ^ within);
  match
    Filename.dirname
      (String.sub file (String.length within)
         (String.length file - String.length within))
  with
  | "." -> ""
  | directory ->
      String.concat "/"
        (List.map Places.snake (String.split_on_char '/' directory))

(* A document's library: its document, and its path items, parameters and
   responses, each told by its directory. *)
let document library document ~within =
  let at place = directory_of ~within place in
  let found =
    List.map
      (fun (directory, named) -> (directory, qualified library named))
      (modules library ~flat:true)
  in
  let of_kind place =
    List.filter_map
      (fun (directory, named) ->
        if directory = at place then Some named else None)
      found
  in
  let documents = of_kind (Document document) in
  let path_items = of_kind (Path_item (document, "")) in
  let parameters = of_kind (Parameter (document, "")) in
  let responses = of_kind (Response (document, "")) in
  let kinds =
    List.map
      (fun place -> at place)
      [
        Path_item (document, "");
        Parameter (document, "");
        Response (document, "");
      ]
  in
  List.iter
    (fun (directory, named) ->
      if (not (List.mem directory kinds)) && directory <> at (Document document)
      then refuse "%s is in %s/, where Places places nothing" named directory)
    found;
  let document =
    match documents with
    | [ named ] when named = "Definitions_" ^ library ^ ".Openapi" -> named
    | _ ->
        refuse "%s/ holds no OpenAPI document as its openapi.ml alone" library;
        ""
  in
  (document, path_items, parameters, responses)

let list names =
  "[\n"
  ^ String.concat "" (List.map (fun named -> "    " ^ named ^ ".v;\n") names)
  ^ "  ]"

let schemas () =
  print_string
    ("(* definitions/schemas/'s index, written by compiler/index from its \
      files. *)\n\n\
      let schemas = "
    ^ list (List.map snd (modules "schemas" ~flat:true))
    ^ "\n")

let definitions () =
  let gateway, gateway_items, gateway_parameters, gateway_responses =
    document "gateway" Gateway ~within:""
  in
  let archivist, archivist_items, archivist_parameters, archivist_responses =
    document "archivist" Archivist ~within:(Places.document_directory Archivist)
  in
  let tables =
    List.map
      (fun (directory, named) ->
        let field =
          String.concat "_"
            (String.split_on_char '/' directory
            @ [
                String.uncapitalize_ascii
                  (List.nth (List.rev (String.split_on_char '.' named)) 0);
              ])
        in
        (field, qualified "tables" named))
      (modules "tables" ~flat:false)
  in
  let cases =
    List.map
      (fun (_, named) -> qualified "corpus" named)
      (modules "corpus" ~flat:false)
  in
  match !refused with
  | [] ->
      print_string
        ("(* definitions/'s index, written by compiler/index from its files. \
          *)\n\n\
          let gateway = " ^ gateway ^ ".v\nlet archivist = " ^ archivist
       ^ ".v\nlet path_items = "
        ^ list (gateway_items @ archivist_items)
        ^ "\nlet parameters = "
        ^ list (gateway_parameters @ archivist_parameters)
        ^ "\nlet responses = "
        ^ list (gateway_responses @ archivist_responses)
        ^ "\nlet schemas = Definitions_schemas.Index.schemas"
        ^ "\n\nlet tables : Tables.t =\n  {\n"
        ^ String.concat ""
            (List.map
               (fun (field, named) ->
                 "    " ^ field ^ " = snd (Author.lower " ^ named ^ ".v);\n")
               tables)
        ^ "  }\n\nlet cases = " ^ list cases ^ "\n")
  | refusals ->
      List.iter prerr_endline (List.rev refusals);
      exit 1

let () = if index = "schemas" then schemas () else definitions ()
