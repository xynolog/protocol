(* A message more than one service logs is stated once, in
   service-telemetry/messages.json: no service's own messages.json logs a
   message that table states. *)

let shared = "service-telemetry/messages.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let text = function Some (`String s) -> Some s | _ -> None

let logged file read_json =
  match Option.bind (read_json file) (at "/logged") with
  | Some (`List rows) -> rows
  | _ -> []

let refusals ~(read_json : string -> Yojson.Safe.t option) =
  let stated =
    List.filter_map
      (fun row -> text (at "/message" row))
      (logged shared read_json)
  in
  List.concat_map
    (fun service ->
      let file = service ^ "/messages.json" in
      List.concat
        (List.mapi
           (fun i row ->
             match text (at "/message" row) with
             | Some message when List.mem message stated ->
                 [
                   {
                     Decode.file;
                     pointer = "/logged" / string_of_int i / "message";
                     message =
                       Printf.sprintf
                         "%S is %s's, which every service it names logs from \
                          there"
                         message shared;
                   };
                 ]
             | _ -> [])
           (logged file read_json)))
    Places.services
