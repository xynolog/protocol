(* ConversationId's pattern is built of the names it refuses, with no
   lookahead. It takes every text an id's characters can write but those names,
   and nothing longer or shorter than an id is: asked of each text no longer
   than a name, of each name with more before it or after it, and of the
   longest id. *)

module Id = Definitions_schemas.Conversation_id

let pattern = "^" ^ Id.id ^ "$"
let taken = Pattern.matches pattern

let characters =
  List.of_seq (String.to_seq "abcdefghijklmnopqrstuvwxyz0123456789_-")

(* What a name is not taken with beside it: a character no id has. *)
let others = [ "."; "A"; "/"; " "; "\n"; "\xc3\xa9" ]

let says expected text =
  if taken text <> expected then
    Alcotest.failf "%S is %s" text (if expected then "refused" else "taken")

let rec each length text ask =
  ask text;
  if length > 0 then
    List.iter
      (fun c -> each (length - 1) (text ^ String.make 1 c) ask)
      characters

let short () =
  each 4 "" (fun text ->
      says (text <> "" && not (List.mem text Id.refused_on_windows)) text)

let beside () =
  List.iter
    (fun name ->
      List.iter
        (fun c ->
          let one = String.make 1 c in
          List.iter
            (fun text -> says (not (List.mem text Id.refused_on_windows)) text)
            [ name ^ one; one ^ name ])
        characters;
      List.iter
        (fun other ->
          says false (name ^ other);
          says false (other ^ name))
        others)
    Id.refused_on_windows

let longest () =
  List.iter
    (fun name ->
      let long length = name ^ String.make (length - String.length name) 'a' in
      says true (long 128);
      says false (long 129))
    Id.refused_on_windows

let () =
  let case name test = Alcotest.test_case name `Quick test in
  Alcotest.run "conversation_id"
    [
      ( "pattern",
        [
          case "takes every text of one to four characters but the names" short;
          case "takes a name with more beside it" beside;
          case "takes at most 128 characters" longest;
        ] );
    ]
