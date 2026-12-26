(* A conversation in the graph a Weaver builds (WEAVER.md § The fold, § What
   the graph holds, § Reconcile, § Rebuild): its turns with their order and
   their branches, the message of each and the texts a model was given in it,
   held to its log; and how the Weaver brings one back that it missed or that
   the graph lost. No signal says how far a conversation's log is taken, so a
   case waits on the graph itself. *)

open Xynolog_conformance
open Support
open Conversing

let ada (w : W.t) = W.person w "ada"

let say (w : W.t) ?prior ?run id turn text =
  said w.kb ~did:(ada w).did id turn (message ?prior ?run ("Turn " ^ turn)) text

(* A question, its answer, and another answer to it that a run made with
   [texts]: the resources that are their messages. *)
let branching (w : W.t) ?given id =
  let asked = say w id "q" "Which rivers meet here?" in
  let answered = say w ~prior:"q" id "a" "The Cedar and the Iowa." in
  started (ada w) ?given ~answers:"q" id "r";
  let otherwise = say w ~prior:"q" ~run:"r" id "b" "Two of them." in
  [ asked; answered; otherwise ]

(* Return once the graph holds of [id] what its log says. *)
let as_its_log_says (w : W.t) id =
  let intended = intended w.kb id in
  match
    Run.eventually ("the graph to hold the conversation " ^ id) 20.0 (fun () ->
        match G.conversation w.graph id with
        | Some held when held = intended -> Some ()
        | _ -> None)
  with
  | () -> ()
  | exception Run.Timed_out _ ->
      Check.equal
        ("the conversation " ^ id ^ " in the graph")
        intended
        (Option.value (G.conversation w.graph id) ~default:`Null)

let holds_what_its_log_says (w : W.t) =
  let id = Fresh.uuid () in
  let instructions =
    given w.kb ~did:(ada w).did "instructions" "Answer in one sentence.\n"
  in
  let messages = branching w ~given:[ instructions ] id in
  as_its_log_says w id;
  W.caught_up w (instructions :: messages);
  List.iter (as_the_record_says w) messages;
  (* What each was made as is on the resource, whichever log was taken
     first. *)
  let made_as resource_id =
    match G.resource w.graph resource_id with
    | Some resource -> Check.at resource [ "madeAs" ]
    | None -> failwith ("the graph holds no resource " ^ resource_id)
  in
  Check.equal "what a message was made as" (str "message")
    (made_as (List.hd messages));
  Check.equal "what a text a model was given was made as" (str "instructions")
    (made_as instructions);
  (* A message is linked to nothing by its conversation. *)
  Check.equal "where the first message's links go" (`List [])
    (`List
       (List.map
          (fun (to_, _) -> str (G.id_of to_))
          (G.links_from w.graph (List.hd messages))));
  (* A turn that points to a resource that was there. *)
  let there = uploaded w "There before" in
  ignore
    (Archivist_world.ask (ada w) "yield:add-turn"
       (of_conversation id
          (ids [ ("turnId", "c"); ("priorTurnId", "b"); ("resourceId", there) ]))
      : Yojson.Safe.t);
  as_its_log_says w id;
  W.restart w;
  let health = W.health w in
  Check.matching "how it follows the record"
    [ ("sweep", str "done"); ("stopped", `Int 0); ("refused", `Int 0) ]
    (Check.at health [ "following" ]);
  Check.equal "how many its reconcile found divergent" (`Int 0)
    (`Int (count health "divergent"));
  Check.that "its reconcile checked the conversation"
    (count health "conversationsChecked" >= 1)

let takes_what_it_missed (w : W.t) =
  let id = Fresh.uuid () in
  ignore (say w id "q" "Where does it rise?" : string);
  as_its_log_says w id;
  ignore (W.stop w : int option);
  ignore (say w ~prior:"q" id "a" "In Minnesota." : string);
  let begun = Fresh.uuid () in
  ignore (branching w begun : string list);
  W.start w;
  as_its_log_says w id;
  as_its_log_says w begun

let heals_what_was_lost (w : W.t) =
  let lost = Fresh.uuid () and kept = Fresh.uuid () in
  let messages = branching w lost in
  ignore (branching w kept : string list);
  as_its_log_says w lost;
  as_its_log_says w kept;
  W.caught_up w messages;
  ignore (W.stop w : int option);
  W.lose_conversation w lost;
  W.start w;
  (* Its cursor says the log was taken, so its sweep takes nothing:
     reconcile is what finds it. *)
  let health = W.health w in
  Check.matching "what its reconcile found"
    [
      ("divergent", `Int 1);
      ("healed", `Int 1);
      ("healFailures", `Int 0);
      ("orphaned", `Int 0);
    ]
    (summary health);
  as_its_log_says w lost;
  as_its_log_says w kept

(* The reply a rebuild must have: answered on the operation's result. *)
let rebuilt (answer : Archivist_world.answer) =
  Check.that
    ("the rebuild is answered with its result: "
    ^ Yojson.Safe.to_string answer.payload)
    answer.ok

let survives_a_rebuild (w : W.t) =
  let id = Fresh.uuid () in
  let messages = branching w id in
  as_its_log_says w id;
  W.caught_up w messages;
  rebuilt (W.rebuild ~resource_id:(List.hd messages) w);
  as_the_record_says w (List.hd messages);
  as_its_log_says w id;
  rebuilt (W.rebuild w);
  List.iter (as_the_record_says w) messages;
  as_its_log_says w id

let tests implementations =
  in_world implementations "conversations"
    ~category:[ "a conversation in the graph" ]
    [
      Case.case
        "is what its log says: its turns, two answers to one question as two \
         branches, their messages and the texts a model was given, and its own \
         reconcile finds nothing wrong with it"
        holds_what_its_log_says;
      Case.case
        "is brought up to its log's end when the Weaver starts again, and so \
         is one begun while it was down"
        takes_what_it_missed;
      Case.case
        "is rebuilt from its log when the graph lost it, and no other with it"
        heals_what_was_lost;
      Case.case
        "keeps the turn whose message is rebuilt, and is rebuilt with the \
         whole graph"
        survives_a_rebuild;
    ]
