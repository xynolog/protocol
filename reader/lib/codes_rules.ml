(* What errors/codes.json's vocabularies are named and read from agree with
   what states them elsewhere.
   - A schema that says its string is a code ([x-xynolog-codes]) names the
     vocabularies it is a code of, each once: each a vocabulary
     errors/codes.json states, one of its members that lists codes. The
     vocabularies one schema names share no code, so a code it holds is a
     code of one of them.
   - Each of a transport code's [limitRefusals] is a refusal the gateway
     makes: a row of gateway/messages.json with its status and code. *)

let table = "errors/codes.json"
let messages = "gateway/messages.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

let codes_of = function
  | `Assoc fields -> (
      match List.assoc_opt "codes" fields with
      | Some (`List codes) ->
          List.filter_map
            (function
              | `Assoc row -> (
                  match List.assoc_opt "code" row with
                  | Some (`String code) -> Some code
                  | _ -> None)
              | _ -> None)
            codes
      | _ -> [])
  | _ -> []

(* Each vocabulary, by its name, with its codes. *)
let vocabularies = function
  | `Assoc members ->
      List.filter_map
        (fun (name, value) ->
          match value with
          | `Assoc fields when List.mem_assoc "codes" fields ->
              Some (name, codes_of value)
          | _ -> None)
        members
  | _ -> []

(* The codes of errors/codes.json's vocabulary of each name: what [Validate]
   holds a string an [x-xynolog-codes] names it in to. *)
let codes ~(read_json : string -> Yojson.Safe.t option) : Validate.codes =
 fun name ->
  Option.bind (read_json table) (fun json ->
      List.assoc_opt name (vocabularies json))

(* Each [x-xynolog-codes] in [json], by its schema's pointer. *)
let rec named pointer : Yojson.Safe.t -> (string * Yojson.Safe.t) list =
  function
  | `Assoc members ->
      List.concat_map
        (fun (key, value) ->
          (if key = "x-xynolog-codes" then [ (pointer, value) ] else [])
          @ named (pointer / key) value)
        members
  | `List items ->
      List.concat
        (List.mapi (fun i v -> named (pointer / string_of_int i) v) items)
  | _ -> []

let vocabulary_names ~schema_files ~(read_json : string -> Yojson.Safe.t option)
    =
  match read_json table with
  | None ->
      [
        {
          Decode.file = table;
          pointer = "";
          message = "is missing: x-xynolog-codes names its vocabularies";
        };
      ]
  | Some codes ->
      let known = vocabularies codes in
      let names = List.map fst known in
      List.concat_map
        (fun file ->
          match read_json file with
          | None -> []
          | Some json ->
              List.concat_map
                (fun (pointer, value) ->
                  let refuse message = { Decode.file; pointer; message } in
                  let stated =
                    match value with
                    | `List items ->
                        List.filter_map
                          (function `String name -> Some name | _ -> None)
                          items
                    | _ -> []
                  in
                  let unknown =
                    List.filter_map
                      (fun name ->
                        if List.mem_assoc name known then None
                        else
                          Some
                            (refuse
                               (Printf.sprintf
                                  "x-xynolog-codes names %S, which is no \
                                   vocabulary of %s (%s)"
                                  name table (String.concat ", " names))))
                      stated
                  in
                  let rec pairs = function
                    | [] -> []
                    | name :: rest ->
                        List.map (fun other -> (name, other)) rest @ pairs rest
                  in
                  let twice =
                    List.filter_map
                      (fun (name, other) ->
                        if name = other then
                          Some
                            (refuse
                               (Printf.sprintf "x-xynolog-codes names %S twice"
                                  name))
                        else None)
                      (pairs stated)
                  in
                  let shared =
                    List.concat_map
                      (fun (name, other) ->
                        match
                          (List.assoc_opt name known, List.assoc_opt other known)
                        with
                        | Some these, Some those when name <> other ->
                            List.filter_map
                              (fun code ->
                                if List.mem code those then
                                  Some
                                    (refuse
                                       (Printf.sprintf
                                          "x-xynolog-codes names %S and %S, \
                                           which share the code %S"
                                          name other code))
                                else None)
                              these
                        | _ -> [])
                      (pairs stated)
                  in
                  unknown @ twice @ shared)
                (named "" json))
        schema_files

let limit_refusals ~(read_json : string -> Yojson.Safe.t option) =
  match (read_json table, read_json messages) with
  | Some codes, Some gateway ->
      let field name = function
        | `Assoc members -> List.assoc_opt name members
        | _ -> None
      in
      let list = function Some (`List items) -> items | _ -> [] in
      let made =
        List.map
          (fun row -> (field "status" row, field "code" row))
          (list (field "messages" gateway))
      in
      List.concat
        (List.mapi
           (fun i row ->
             List.concat
               (List.mapi
                  (fun j refusal ->
                    let pair = (field "status" refusal, field "code" refusal) in
                    if List.mem pair made then []
                    else
                      [
                        {
                          Decode.file = table;
                          pointer =
                            "" / "transport" / "codes" / string_of_int i
                            / "limitRefusals" / string_of_int j;
                          message =
                            Printf.sprintf "is %s, which no row of %s states"
                              (Yojson.Safe.to_string refusal)
                              messages;
                        };
                      ])
                  (list (field "limitRefusals" row))))
           (list (Option.bind (field "transport" codes) (field "codes"))))
  | _ -> []

let refusals ~schema_files ~(read_json : string -> Yojson.Safe.t option) =
  limit_refusals ~read_json @ vocabulary_names ~schema_files ~read_json
