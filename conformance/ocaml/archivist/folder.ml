(* The knowledge base's folder (ARCHIVIST.md § The record on disk): what an
   Archivist leaves in it is of the kinds
   definitions/tables/archivist/layout.ml lists and of no other, and one started
   on definitions/tables/archivist/example_cases.ml comes to what the example says its
   record adds up to. *)

open Xynolog_conformance
open Support
open Case
module F = Knowledge_base_folder
module Layout = Xynolog_protocol.Tables.Archivist_layout

(* The kinds of file in the folder that somebody writes, by [written_by]. *)
let kinds_written_by written_by =
  List.filter_map
    (fun (kind, (file : Layout.knowledge_base_file)) ->
      if file.written_by = written_by then Some kind else None)
    (Xynolog_protocol.Layout_rules.files (A.layout ()))

(* A conversation, a text a model is given and an anchored text, beside what any
   resource leaves: each kind of file an Archivist writes. *)
let of_its_kinds (w : A.t) =
  let did = World.person_did w.world "ada" in
  let conversation = Fresh.uuid () in
  let content = "A page\n" in
  let id =
    A.created w did
      (("format", "application/pdf") :: fields "A page" "file://a/page.pdf")
      content
  in
  ignore
    (A.add_text w did id
       (Page_anchored_text.stated (A.sha256 content))
       (Page_anchored_text.saying "A page")
      : string);
  ignore
    (Conversing.said w ~did conversation "q"
       (Conversing.message "A question")
       "What is on the page?\n"
      : string);
  ignore (Conversing.given w ~did "instructions" "Be brief.\n" : string);
  let ada = A.person w "ada" in
  ignore (A.ask ada "mark:archive" (on id) : Yojson.Safe.t);
  recorded w (Principal did) "ada's name" (of_type "principal:profiled");
  Check.equal "the kinds of file it holds"
    (strs (sorted (kinds_written_by Archivist @ [ "projectFile" ])))
    (strs (List.sort_uniq compare (List.map F.kind_of (F.files w))))

(* ── The example ─────────────────────────────────────────────────────── *)

let example = F.example

(* The knowledge base the example is, by its project file. *)
let kb : Protocol.kb =
  let project =
    match
      List.find_opt
        (fun (file : F.Example.files_item) ->
          file.path = (A.layout ()).files.project_file.path)
        (example ()).files
    with
    | Some { value = Some value; _ } -> value
    | _ -> failwith "the example has no project file"
  in
  let domain = A.string_member "domain" (Check.at project [ "site" ]) in
  {
    name = A.string_member "name" (Check.at project [ "project" ]);
    domain;
    did = "did:web:" ^ domain;
    resource = "https://" ^ domain;
  }

let written (dirs : A.dirs) =
  List.iter
    (fun (path, text) -> A.write_file (dirs.root // path) text)
    (F.files_of (example ()))

(* A view, its representations in the order of their checksums: where one is in
   the list says nothing. *)
let in_no_order view =
  match Protocol.at view [ "resource"; "representations" ] with
  | Some (`List representations) ->
      Edit.set_at
        [ "resource"; "representations" ]
        (`List (sorted representations))
        view
  | _ -> view

(* The conversation [id] is answered as [conversation], and each of its runs as
   one of [runs]. *)
let holds_conversation w id conversation runs =
  Check.equal ("the conversation " ^ id) conversation
    (json_of "the conversation" (A.conversation w id));
  List.iter
    (fun run ->
      let run_id = A.string_member "runId" (Check.at run [ "run" ]) in
      Check.equal ("the run " ^ run_id) run
        (json_of "the run" (A.run w id run_id)))
    runs

let comes_to_its_state (w : A.t) =
  let example = example () in
  let made = A.files_under w.dirs.state_home in
  Check.equal "the files it makes"
    (strs
       (sorted
          (List.map
             (fun (file : F.Example.derived_item) -> file.path)
             example.derived)))
    (strs (sorted (List.map fst made)));
  List.iter
    (fun (file : F.Example.derived_item) ->
      Check.equal file.path (in_no_order file.value)
        (in_no_order (Yojson.Safe.from_string (List.assoc file.path made))))
    example.derived;
  List.iter
    (fun (given : F.Example.conversations_item) ->
      holds_conversation w
        (A.string_member "conversationId" given.conversation)
        given.conversation given.runs)
    example.conversations

let left_as_it_was (w : A.t) =
  let files named =
    `Assoc (sorted (List.map (fun (path, text) -> (path, str text)) named))
  in
  Check.equal "the files in the folder"
    (files
       (List.map
          (fun (file : F.Example.files_item) -> (file.path, file.text))
          (example ()).files))
    (files (F.files w))

let tests implementations =
  with_archivist implementations "the knowledge base's folder"
    [
      case "holds files of the kinds the layout lists, and of no other"
        of_its_kinds;
    ]
  @ with_archivist implementations ~kb ~git_sync:false ~before:written
      "the example of a knowledge base"
      [
        case "adds up to the state it says" comes_to_its_state;
        case "is left as it was by the Archivist that starts on it"
          left_as_it_was;
      ]
