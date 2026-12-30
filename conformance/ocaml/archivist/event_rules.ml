(* What each event of the record changes (ARCHIVIST.md § What each event
   changes): an Archivist started on the streams of
   definitions/tables/archivist/event_rule_cases.ml, and of those that Lean
   writes (lean_event_rule_cases.ml), shows of each what its case says it comes
   to, and answers no conversation whose last event does not
   fit. *)

open Xynolog_conformance
open Support
open Case
module Cases = Xynolog_protocol.Tables.Archivist_event_rule_cases

let stream_of (given : Cases.cases_item) = A.stream_of (List.hd given.events)

(* Each of [streams], the events of one, in the working tree. *)
let written streams (dirs : A.dirs) =
  List.iter
    (fun events ->
      A.write_file
        (dirs.root
        // A.directory_of (A.stream_of (List.hd events))
        // A.first_event_file ())
        (String.concat ""
           (List.map (fun event -> Yojson.Safe.to_string event ^ "\n") events)))
    streams

(* Somebody none of the cases names, since whoever asks comes to have a name. *)
let asker w = A.person w "cara"

let comes_to (given : Cases.cases_item) (w : A.t) =
  let answered operation payload member =
    Check.at (A.ask (asker w) operation payload) [ member ]
  in
  match (stream_of given, given.comes_to) with
  | A.Resource id, View { view } ->
      Check.equal "its view" (Folder.in_no_order view)
        (Folder.in_no_order (Support.view w id))
  | A.Vocabulary, Vocabulary { entity_types; tag_schemas } ->
      Check.equal "the entity types"
        (Check.at entity_types [ "entityTypes" ])
        (answered "browse:entity-types-requested" (`Assoc []) "entityTypes");
      Check.equal "the tag schemas"
        (Check.at tag_schemas [ "tagSchemas" ])
        (answered "browse:tag-schemas-requested" (`Assoc []) "tagSchemas")
  | A.Conversation id, Conversation { conversation; runs } ->
      Folder.holds_conversation w id conversation runs
  | A.Conversation id, Misfit ->
      Check.that "it is not answered" ((A.conversation w id).status <> 200);
      Check.equal "the list of those asked for" (`List [])
        (answered "browse:conversations-requested"
           (`Assoc [ ("conversationIds", strs [ id ]) ])
           "conversations")
  | _ -> failwith "it comes to what a stream of its kind does not"

(* A knowledge base has one vocabulary, so each case of it has a world of its
   own; every other stream is in one. *)
let tests implementations =
  let tables = Protocol.tables () in
  let of_the_vocabulary, others =
    List.partition
      (fun given -> stream_of given = A.Vocabulary)
      (tables.archivist_event_rule_cases.cases
      @ Xynolog_protocol.Event_case_rules.of_lean
          tables.archivist_lean_event_rule_cases)
  in
  let on title cases =
    with_archivist implementations ~kb:Folder.kb ~git_sync:false
      ~before:
        (written
           (List.map (fun (given : Cases.cases_item) -> given.events) cases))
      title
      (List.map
         (fun (given : Cases.cases_item) -> case given.why (comes_to given))
         cases)
  in
  on "what each event changes" others
  @ List.concat
      (List.mapi
         (fun i given ->
           on
             (Printf.sprintf "what each event of the vocabulary changes (%d)"
                (i + 1))
             [ given ])
         of_the_vocabulary)
