(* A message more than one service logs is stated once, in
   service-telemetry/messages.json: no service's own messages.json logs a
   message that table states.

   The logger writes members of its own on a line, and
   service-telemetry/log-lines.json names them: no row of either logs a fact by
   one of those names, which would be two members of one name. *)

let shared = "service-telemetry/messages.json"
let lines = "service-telemetry/log-lines.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let text = function Some (`String s) -> Some s | _ -> None

let logged file read_json =
  match Option.bind (read_json file) (at "/logged") with
  | Some (`List rows) -> rows
  | _ -> []

(* Every member the logger writes itself, whichever part of a line it is. *)
let written read_json =
  match Option.bind (read_json lines) (at "/logger/json") with
  | Some (`Assoc parts) ->
      List.concat_map
        (function
          | _, `String name -> [ name ]
          | _, `List names ->
              List.filter_map (fun name -> text (Some name)) names
          | _ -> [])
        parts
  | _ -> []

(* Each fact a row is logged with, by its name, and where the row names it. *)
let facts row =
  (match at "/fields" row with
    | Some (`Assoc fields) ->
        List.map (fun (name, _) -> (name, "/fields" / name)) fields
    | _ -> [])
  @
  match at "/carries" row with
  | Some (`List names) ->
      List.concat
        (List.mapi
           (fun i name ->
             match name with
             | `String name -> [ (name, "/carries" / string_of_int i) ]
             | _ -> [])
           names)
  | _ -> []

let twice_written ~read_json =
  let written = written read_json in
  List.concat_map
    (fun file ->
      List.concat
        (List.mapi
           (fun i row ->
             List.filter_map
               (fun (name, pointer) ->
                 if List.mem name written then
                   Some
                     {
                       Decode.file;
                       pointer = ("/logged" / string_of_int i) ^ pointer;
                       message =
                         Printf.sprintf
                           "%s is a name the logger writes itself (%s)" name
                           lines;
                     }
                 else None)
               (facts row))
           (logged file read_json)))
    (shared
    :: List.map (fun service -> service ^ "/messages.json") Places.services)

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
  @ twice_written ~read_json
