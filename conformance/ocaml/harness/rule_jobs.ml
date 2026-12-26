(* The id of a job a rule asks for (definitions/tables/jobs/id_cases.ml). *)

(* definitions/tables/dispatcher/rules.ml's row for texts. *)
let for_texts () =
  match (Protocol.tables ()).dispatcher_rules.rules with
  | [ rule ] -> rule
  | rules ->
      failwith
        (Printf.sprintf
           "definitions/tables/dispatcher/rules.ml has %d rules, and this \
            suite knows of one"
           (List.length rules))

(* Its name, which is all that JobRule admits. *)
let name () =
  match Protocol.json_of "components/schemas/JobRule.json" with
  | Some schema -> (
      match Check.list schema [ "enum" ] with
      | [ `String name ] -> name
      | _ -> failwith "JobRule names another number of rules than one")
  | None -> failwith "the protocol has no JobRule"

let derived ~resource_id ~checksum number =
  let lines = [ name (); resource_id; checksum; string_of_int number ] in
  let digest =
    Digestif.SHA256.(to_hex (digest_string (String.concat "\n" lines)))
  in
  "job-" ^ String.sub digest 0 32

(* definitions/tables/jobs/id_cases.ml's every case, given the id the rule
   gives it. *)
let ids_checked =
  lazy
    (List.iter
       (fun (case : Xynolog_protocol.Tables.Jobs_id_cases.cases_item) ->
         let id =
           derived ~resource_id:case.resource_id ~checksum:case.checksum
             case.number
         in
         if id <> case.id then
           failwith
             (Printf.sprintf "%s: the rule gives %s, and the case has %s"
                case.why id case.id))
       (Protocol.tables ()).jobs_id_cases.cases)
