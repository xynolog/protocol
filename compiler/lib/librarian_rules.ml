(* The Librarian's tables agree with what they name.

   - librarian/answer-formats.json has a row for each prompt
     librarian/prompt-cases.json's elements names, each once, and no other.
     A row's element is the schema elements names for its prompt without its
     $schema and $id.
   - A refusal of librarian/messages.json that is a shared one names a refusal
     of service-environment/boot-refusals.json. *)

let formats = "librarian/answer-formats.json"
let prompts = "librarian/prompt-cases.json"
let messages = "librarian/messages.json"
let boot_refusals = "service-environment/boot-refusals.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let text = function Some (`String s) -> Some s | _ -> None
let members = function Some (`Assoc members) -> members | _ -> []
let shown words = "[" ^ String.concat "," words ^ "]"

(* [json] with every object's members in order of their names. *)
let rec canonical : Yojson.Safe.t -> Yojson.Safe.t = function
  | `Assoc members ->
      `Assoc
        (List.sort
           (fun (a, _) (b, _) -> compare a b)
           (List.map (fun (name, value) -> (name, canonical value)) members))
  | `List items -> `List (List.map canonical items)
  | other -> other

let refusals ~ids ~(read_json : string -> Yojson.Safe.t option) =
  let found = ref [] in
  let refuse_in file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let refuse pointer fmt = refuse_in formats pointer fmt in
  let elements = members (Option.bind (read_json prompts) (at "/elements")) in
  let rows =
    match Option.bind (read_json formats) (at "/formats") with
    | Some (`List rows) -> rows
    | _ -> []
  in
  let named = List.sort compare (List.map fst elements) in
  let stated =
    List.sort compare (List.filter_map (fun row -> text (at "/name" row)) rows)
  in
  if stated <> named then
    refuse "/formats" "the formats are %s, and %s's elements names %s"
      (shown stated) prompts (shown named);
  List.iteri
    (fun i row ->
      let schema =
        Option.bind
          (text (at "/name" row))
          (fun name ->
            match
              List.assoc_opt "$ref" (members (List.assoc_opt name elements))
            with
            | Some (`String target) ->
                let file, pointer =
                  Decode.resolve ids { target; file = prompts; pointer = "" }
                in
                Option.map
                  (fun schema -> (file, schema))
                  (Option.bind (read_json file) (at pointer))
            | _ -> None)
      in
      match (schema, at "/element" row) with
      | Some (file, `Assoc schema), Some element ->
          let without_name =
            List.filter
              (fun (name, _) -> name <> "$schema" && name <> "$id")
              schema
          in
          if canonical element <> canonical (`Assoc without_name) then
            refuse
              ("/formats" / string_of_int i / "element")
              "is not %s without its $schema and $id" file
      | _ -> ())
    rows;
  let rows_of file member =
    match Option.bind (read_json file) (at member) with
    | Some (`List rows) -> rows
    | _ -> []
  in
  let shared =
    List.filter_map
      (fun row -> text (at "/name" row))
      (rows_of boot_refusals "/refusals")
  in
  List.iteri
    (fun i row ->
      match text (at "/bootRefusal" row) with
      | Some name when not (List.mem name shared) ->
          refuse_in messages
            ("/boot" / string_of_int i / "bootRefusal")
            "%s is no refusal of %s" name boot_refusals
      | _ -> ())
    (rows_of messages "/boot");
  List.rev !found
