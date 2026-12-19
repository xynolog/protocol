(* A refusal to start more than one service writes is stated once, in
   service-environment/boot-refusals.json: a service's own messages.json
   names such a one by its row there, and by no name that table lacks, and
   words none of its own under a name that table has. *)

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
             let refuse member message =
               [
                 {
                   Decode.file;
                   pointer = "/boot" / string_of_int i / member;
                   message;
                 };
               ]
             in
             match (text (at "/bootRefusal" row), text (at "/name" row)) with
             | Some name, _ when not (List.mem name stated) ->
                 refuse "bootRefusal"
                   (Printf.sprintf "%s is no refusal of %s" name shared)
             | None, Some name when List.mem name stated ->
                 refuse "refusal"
                   (Printf.sprintf
                      "words %s, which %s states: its row there is named by \
                       bootRefusal"
                      name shared)
             | _ -> [])
           (rows file "/boot" read_json)))
    Places.services
