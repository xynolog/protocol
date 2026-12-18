(* The inference tables agree with what they name.

   - inference/provider-keys.json says of each provider whether it takes a
     key, and what it is called: the providers InferenceProvider names, each
     once, and no other, and no two of them called one name. *)

let keys = "inference/provider-keys.json"
let provider = "components/schemas/InferenceProvider.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let shown words = "[" ^ String.concat "," words ^ "]"

let refusals ~(read_json : string -> Yojson.Safe.t option) =
  let named =
    match Option.bind (read_json provider) (at "/enum") with
    | Some (`List values) ->
        List.filter_map (function `String s -> Some s | _ -> None) values
    | _ -> []
  in
  let members =
    match Option.bind (read_json keys) (at "/providers") with
    | Some (`Assoc members) -> members
    | _ -> []
  in
  let stated = List.sort compare (List.map fst members) in
  let named = List.sort compare named in
  let unnamed =
    if stated = named then []
    else
      [
        {
          Decode.file = keys;
          pointer = "/providers";
          message =
            Printf.sprintf
              "the providers are %s, and InferenceProvider's are %s"
              (shown stated) (shown named);
        };
      ]
  in
  let called =
    List.filter_map
      (fun (name, entry) ->
        match at "/called" entry with
        | Some (`String called) -> Some (name, called)
        | _ -> None)
      members
  in
  let called_twice =
    List.concat
      (List.mapi
         (fun i (name, words) ->
           match
             List.find_opt
               (fun (_, earlier) -> earlier = words)
               (List.filteri (fun j _ -> j < i) called)
           with
           | Some (first, _) ->
               [
                 {
                   Decode.file = keys;
                   pointer = "/providers" / name / "called";
                   message =
                     Printf.sprintf "%s is what %s is called" words first;
                 };
               ]
           | None -> [])
         called)
  in
  unnamed @ called_twice
