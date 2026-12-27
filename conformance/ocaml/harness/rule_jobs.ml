(* The id of a job a rule asks for (definitions/tables/steward/id_cases.ml). *)

(* The name of the Steward's rule for texts, the one there is. *)
let name () =
  match (Protocol.tables ()).steward_rules.rules with
  | [ rule ] -> rule.name
  | rules ->
      failwith
        (Printf.sprintf
           "definitions/tables/steward/rules.ml has %d rules, and this suite \
            knows of one"
           (List.length rules))

let of_rule rule ~resource_id ~checksum number =
  let lines = [ rule; resource_id; checksum; string_of_int number ] in
  let digest =
    Digestif.SHA256.(to_hex (digest_string (String.concat "\n" lines)))
  in
  "job-" ^ String.sub digest 0 32

let derived ~resource_id ~checksum number =
  of_rule (name ()) ~resource_id ~checksum number

(* definitions/tables/steward/id_cases.ml's every case, given the id its rule
   gives it. *)
let ids_checked =
  lazy
    (List.iter
       (fun (case : Xynolog_protocol.Tables.Steward_id_cases.cases_item) ->
         let id =
           of_rule case.rule ~resource_id:case.resource_id
             ~checksum:case.checksum case.number
         in
         if id <> case.id then
           failwith
             (Printf.sprintf "%s: the rule gives %s, and the case has %s"
                case.why id case.id))
       (Protocol.tables ()).steward_id_cases.cases)
