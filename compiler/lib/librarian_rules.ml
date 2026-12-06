(* The Librarian's tables agree with what they name.

   - librarian/answer-formats.json has a row for each prompt
     librarian/prompt-cases.json's elements names, each once, and no other.
     A row's element is the schema elements names for its prompt without its
     $schema and $id. *)

let formats = "librarian/answer-formats.json"
let prompts = "librarian/prompt-cases.json"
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
  let refuse pointer fmt =
    Printf.ksprintf
      (fun message ->
        found := { Decode.file = formats; pointer; message } :: !found)
      fmt
  in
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
  List.rev !found
