(* The id of a job somebody asks for (definitions/tables/jobs/id_cases.ml). *)

let id ~requester ~resource_id ~key =
  let digest =
    Digestif.SHA256.(
      to_hex
        (digest_string (String.concat "\n" [ requester; resource_id; key ])))
  in
  "job-" ^ String.sub digest 0 32

(* definitions/tables/jobs/id_cases.ml's every case, given the id its rule
   gives it. *)
let ids_checked =
  lazy
    (List.iter
       (fun (case : Xynolog_protocol.Tables.Jobs_id_cases.cases_item) ->
         let given =
           id ~requester:case.requester ~resource_id:case.resource_id
             ~key:case.key
         in
         if given <> case.id then
           failwith
             (Printf.sprintf "%s: the rule gives %s, and the case has %s"
                case.why given case.id))
       (Protocol.tables ()).jobs_id_cases.cases)
