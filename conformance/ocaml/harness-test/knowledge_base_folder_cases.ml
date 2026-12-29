(* What holds a knowledge base's folder, and the example of one, to checksums,
   shards and ids refuses each that is another. *)

open Xynolog_conformance
open Expect
module F = Knowledge_base_folder
module Example = F.Example

(* [text] with [other] in place of each [part], of which there is one or more. *)
let with_ part other text =
  let part = Re.compile (Re.str part) in
  check "the text holds what is to be changed" (Re.execp part text);
  Re.replace_string part ~by:other text

(* [items], the first that is of [kind] changed. *)
let first_changed kind is_of change items =
  let changed = ref false in
  let items =
    List.map
      (fun item ->
        if (not !changed) && is_of item then (
          changed := true;
          change item)
        else item)
      items
  in
  check ("the example has a file of the kind " ^ kind) !changed;
  items

let changed_file kind change (example : Example.cases_item) =
  {
    example with
    files =
      first_changed kind
        (fun (f : Example.files_item) -> F.kind_of (f.path, f.text) = kind)
        change example.files;
  }

let changed_derived kind change (example : Example.cases_item) =
  {
    example with
    derived =
      first_changed kind
        (fun (f : Example.derived_item) -> F.derived_kind_of f.path = kind)
        change example.derived;
  }

(* [path] in another shard than its own. *)
let elsewhere path =
  Re.replace_string
    (Re.compile (Re.Pcre.re "/[0-9a-f]{2}/[0-9a-f]{2}/"))
    ~by:"/00/00/" path

let in_another_shard kind =
  changed_file kind (fun f -> { f with path = elsewhere f.path })

let refuses pattern change () =
  fails "the example changed" pattern (fun () ->
      F.hold_example (change (F.example ())))

let holds () = F.hold_example (F.example ())

let tests =
  List.map
    (fun (name, case) ->
      Testo.create ~category:[ "a knowledge base's folder" ] name case)
    ([ ("holds the example as it is", holds) ]
    @ List.map
        (fun (name, pattern, change) ->
          ("refuses " ^ name, refuses pattern change))
        [
          ( "a file of no kind",
            "is of no kind",
            changed_file "projectFile" (fun f ->
                { f with path = f.path ^ ".old" }) );
          ( "a resource's events in another shard",
            "holds an event of the stream resources/",
            in_another_shard "resourceEvents" );
          ( "a principal's events in another shard",
            "holds an event of the stream principals/",
            in_another_shard "principalEvents" );
          ( "an event of another stream",
            "holds an event of the stream resources/",
            changed_file "resourceEvents" (fun f ->
                {
                  f with
                  text = with_ {|"resourceId":"|} {|"resourceId":"x|} f.text;
                }) );
          ( "an anchored text in another shard",
            "is not in the shard of",
            in_another_shard "anchoredText" );
          ( "a given text at another checksum",
            "is not named by its own checksum",
            changed_file "givenText" (fun f -> { f with text = f.text ^ "\n" })
          );
          ( "a view in another shard",
            "where a derived file is",
            changed_derived "view" (fun f -> { f with path = elsewhere f.path })
          );
          ( "a storage-uri entry of another uri",
            "where a derived file is",
            changed_derived "storageUri" (fun f ->
                {
                  f with
                  value =
                    Edit.set_at [ "uri" ] (`String "file://elsewhere.txt")
                      f.value;
                }) );
          ( "content that is not what a view says of it",
            "what a view says of the file at",
            fun example ->
              {
                example with
                content =
                  List.map
                    (fun (f : Example.content_item) ->
                      { f with text = f.text ^ " " })
                    example.content;
              } );
          ( "a message that is another resource",
            "the resource a turn's message is",
            fun example ->
              {
                example with
                conversations =
                  List.map
                    (fun (c : Example.conversations_item) ->
                      {
                        c with
                        conversation =
                          Edit.set_at [ "conversationId" ] (`String "elsewhere")
                            c.conversation;
                      })
                    example.conversations;
              } );
        ])
