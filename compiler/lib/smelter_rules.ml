(* embedding/requests.json states how each kind of provider is asked: the
   kinds EmbeddingConfig tells apart, each once, and no other. *)

let requests = "embedding/requests.json"
let config = "embedding/EmbeddingConfig.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let keys = function Some (`Assoc members) -> List.map fst members | _ -> []
let shown words = "[" ^ String.concat "," words ^ "]"

let refusals ~(read_json : string -> Yojson.Safe.t option) =
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let kinds =
    List.sort compare
      (keys (Option.bind (read_json config) (at "/discriminator/mapping")))
  in
  let stated =
    List.sort compare
      (keys (Option.bind (read_json requests) (at "/providers")))
  in
  if stated <> kinds then
    refuse requests "/providers"
      "the providers are %s, and EmbeddingConfig's are %s" (shown stated)
      (shown kinds);
  List.rev !found
