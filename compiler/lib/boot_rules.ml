(* A refusal to start more than one service writes is stated once, in
   service-environment/boot-refusals.json: a service's own messages.json
   names such a one by its row there, and by no name that table lacks. *)

let shared = "service-environment/boot-refusals.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let text = function Some (`String s) -> Some s | _ -> None

let rows file member read_json =
  match Option.bind (read_json file) (at member) with
  | Some (`List rows) -> rows
  | _ -> []

let refusals ~(read_json : string -> Yojson.Safe.t option) =
  let stated =
    List.filter_map
      (fun row -> text (at "/name" row))
      (rows shared "/refusals" read_json)
  in
  List.concat_map
    (fun service ->
      let file = service ^ "/messages.json" in
      List.concat
        (List.mapi
           (fun i row ->
             match text (at "/bootRefusal" row) with
             | Some name when not (List.mem name stated) ->
                 [
                   {
                     Decode.file;
                     pointer = "/boot" / string_of_int i / "bootRefusal";
                     message =
                       Printf.sprintf "%s is no refusal of %s" name shared;
                   };
                 ]
             | _ -> [])
           (rows file "/boot" read_json)))
    Places.services
