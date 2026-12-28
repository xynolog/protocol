(* What the suites give a resource as its name, held to the schema of each thing
   that gives one, and to the schema of each that says what a resource is
   called: a name that is recorded is read, however long it is. *)

open Xynolog_conformance
open Expect

let given =
  [
    ("ResourceUpload", "name");
    ("YieldCreateCommand", "name");
    ("YieldCloneCreateCommand", "name");
    ("YieldClonePersistCommand", "name");
    ("GenerationJobRequest", "title");
  ]

let recorded =
  [
    ("ResourceCreatedPayload", "name");
    ("ResourceClonedPayload", "name");
    ("ResourceDescriptor", "name");
    ("ResourceMade", "resourceName");
  ]

(* How [schema] refuses [name] as its [member]: each refusal of that member, and
   none of what else [schema] asks for. *)
let refusals (schema, member) name =
  List.filter
    (String.starts_with ~prefix:("/" ^ member ^ " "))
    (Protocol.against schema (`Assoc [ (member, `String name) ]))

let takes (schema, member) why name =
  let refusals = refusals (schema, member) name in
  check
    (Printf.sprintf "%s's %s takes %s: %s" schema member why
       (String.concat "; " refusals))
    (refusals = [])

let gives () =
  List.iter
    (fun place ->
      takes place "the longest name" Resource_names.longest;
      List.iter
        (fun (why, name, limit) ->
          let what = Printf.sprintf "%s's %s, %s" (fst place) (snd place) why in
          match refusals place name with
          | [ refusal ] -> Resource_names.says_the_limit what limit refusal
          | others ->
              check
                (what ^ ", is refused once: " ^ String.concat "; " others)
                false)
        Resource_names.refused)
    given

let reads () =
  List.iter
    (fun place ->
      List.iter
        (fun (why, name, _) -> takes place why name)
        Resource_names.refused)
    recorded

let tests =
  List.map
    (fun (name, case) -> Testo.create ~category:[ "resource names" ] name case)
    [
      ("are held to their length where one is given", gives);
      ("are read as they are recorded", reads);
    ]
