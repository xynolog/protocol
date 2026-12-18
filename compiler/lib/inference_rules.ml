(* The inference tables agree with what they name.

   - inference/provider-keys.json says whether each provider takes a key:
     the providers InferenceProvider names, each once, and no other. *)

let keys = "inference/provider-keys.json"
let provider = "components/schemas/InferenceProvider.json"
let at pointer json = Decode.at_pointer pointer json
let shown words = "[" ^ String.concat "," words ^ "]"

let refusals ~(read_json : string -> Yojson.Safe.t option) =
  let named =
    match Option.bind (read_json provider) (at "/enum") with
    | Some (`List values) ->
        List.filter_map (function `String s -> Some s | _ -> None) values
    | _ -> []
  in
  let stated =
    match Option.bind (read_json keys) (at "/providers") with
    | Some (`Assoc members) -> List.map fst members
    | _ -> []
  in
  let named = List.sort compare named and stated = List.sort compare stated in
  if stated = named then []
  else
    [
      {
        Decode.file = keys;
        pointer = "/providers";
        message =
          Printf.sprintf "the providers are %s, and InferenceProvider's are %s"
            (shown stated) (shown named);
      };
    ]
