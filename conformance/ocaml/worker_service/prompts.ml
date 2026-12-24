(* The other ways each kind of job is asked: what a mark job's instructions,
   tone, density and languages, or the lack of each
   (WORKER-SERVICE.md § The five kinds of mark job), and a yield job's task and
   structure (§ Generation), make of the prompt its model is sent. Each job,
   its prompt and its request are definitions/tables/worker/prompt_cases.ml's
   case of that name. *)

open Xynolog_conformance
open Support
open Case
module C = Xynolog_protocol.Tables.Worker_generation_choices

(* The cases of definitions/tables/worker/prompt_cases.ml a case asks as its
   file says. *)
let asked =
  [
    "highlighting-dense";
    "commenting-plain";
    "commenting-toned";
    "assessing-plain";
    "assessing-instructed";
    "tagging-language";
  ]

let as_its_file_says name (w : W.t) =
  let job = case_job w.own name in
  Ollama.script w.ollama [ answer "[]" ];
  let served = W.start w in
  let completion = settled served job in
  expect_generations w.ollama [ generation model name ];
  Check.like "its completion"
    (identified job
       [ ("result", `Assoc [ ("found", `Int 0); ("persisted", `Int 0) ]) ])
    completion

(* The yield cases asked here. Between them they state each task and each
   structure of definitions/tables/worker/generation_choices.ml: the compiler
   holds the prompt cases to state each, and this fails where one listed is
   stated by none of these. *)
let generated_as () =
  let names = [ "yield-resource"; "yield-answer"; "yield-summary" ] in
  let choices = (Protocol.tables ()).worker_generation_choices in
  let asked property =
    List.map (fun name -> Check.at (params name) [ property ]) names
  in
  let covers property values =
    let asked = asked property in
    List.iter
      (fun value ->
        if not (List.mem (str value) asked) then
          failwith
            (Printf.sprintf "no yield case asked here has %s as its %s" value
               property))
      values
  in
  covers "task" (List.map (fun (t : C.tasks_item) -> t.value) choices.tasks);
  covers "structure"
    (List.map (fun (s : C.structures_item) -> s.value) choices.structures);
  names

let generation_as_its_file_says name (w : W.t) =
  let job = yield_job w.own ~source:case_source (params name) in
  Ollama.script w.ollama [ answer "Charles Babbage designed it." ];
  let served = W.start w in
  let completion = settled served job in
  expect_generations w.ollama [ generation model name ];
  Check.equal "its completion"
    (generated job (upload_of w) ~truncated:false)
    completion

let descriptive (w : W.t) =
  let job = case_job w.own "linking-descriptive" in
  Ollama.script w.ollama [ answer "[]"; counting 0 ];
  let served = W.start w in
  ignore (settled served job : Yojson.Safe.t);
  expect_generations w.ollama
    [
      generation model "linking-descriptive";
      (* The count is asked of the same text, of the same types, in the same
         words whatever the extraction was asked. *)
      generation model "linking-person-count";
    ]

let tests implementations =
  let in_prompts = in_world implementations "prompts" in
  in_prompts
    ~category:[ "what a mark job asks its model" ]
    (List.map
       (fun name ->
         case
           (Printf.sprintf "asks %s as its file says" name)
           (as_its_file_says name))
       asked
    @ [
        case
          "asks a linking job that takes descriptive references for them, and \
           counts as it does any other"
          descriptive;
      ])
  @ in_prompts
      ~category:[ "what a yield job asks its model" ]
      (List.map
         (fun name ->
           case
             (Printf.sprintf "asks %s as its file says" name)
             (generation_as_its_file_says name))
         (generated_as ()))
