(* retry/rules.json states what each retry rule retries, as sets, and
   retry/cases.json's rows are examples of them. Each set's statuses are in
   ascending order, and its [statusFrom] is above all of them. Every row says
   what the sets say for its status, method and key, and every status a set
   names is retried by some row of its rule, so the rows reach every member.
   [follow]'s codes are each a code of a vocabulary RequestFailureCode names,
   in errors/codes.json's order, and a row of it says what they say for its
   code, and reaches each of them. *)

let file = "retry/rules.json"
let cases = "retry/cases.json"
let request_failure_code = "client/types/RequestFailureCode.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

let refuse file pointer fmt =
  Printf.ksprintf (fun message -> [ { Decode.file; pointer; message } ]) fmt

(* A row of retry/cases.json: its rule, the status it states, what it says,
   and what retry/rules.json says. *)
type row = {
  rule : string;
  status : int option;
  code : string option;
  says : bool;
  sets : bool;
}

let retries_status ?from statuses status =
  List.mem status statuses
  || match from with Some from -> status >= from | None -> false

let row (rules : Tables.Retry_rules.t) : Tables.Retry_cases.rules_item -> row =
  function
  | Boot row ->
      {
        rule = "boot";
        status = Some row.status;
        code = None;
        says = row.retries;
        sets = retries_status rules.boot.statuses row.status;
      }
  | Job row ->
      {
        rule = "job";
        status = Some row.status;
        code = None;
        says = row.retries;
        sets =
          retries_status ~from:rules.job.status_from rules.job.statuses
            row.status;
      }
  | Transport row ->
      let repeatable =
        row.keyed = Some true
        || Option.fold ~none:false
             ~some:(fun method_ ->
               List.mem
                 (String.uppercase_ascii method_)
                 rules.transport.idempotent_methods)
             row.method_
      in
      {
        rule = "transport";
        status = row.status;
        code = None;
        says = row.retries;
        sets =
          repeatable
          && Option.fold ~none:false
               ~some:(retries_status rules.transport.statuses)
               row.status;
      }
  | Refresh row ->
      {
        rule = "refresh";
        status = row.status;
        code = None;
        says = row.retries;
        sets =
          Option.fold ~none:rules.refresh.no_response
            ~some:
              (retries_status ~from:rules.refresh.status_from
                 rules.refresh.statuses)
            row.status;
      }
  | Follow row ->
      {
        rule = "follow";
        status = None;
        code = Some row.code;
        says = row.retries;
        sets = List.mem row.code rules.follow.codes;
      }

let rec ascending = function
  | first :: (second :: _ as rest) -> first < second && ascending rest
  | _ -> true

(* The pattern names every set, so a set retry/rules.json gains fails the
   build until it is read here. *)
let refusals ~(read_json : string -> Yojson.Safe.t option)
    (rules : Tables.Retry_rules.t) (table : Tables.Retry_cases.t) =
  let { Tables.Retry_rules.comment = _; boot; job; transport; refresh; follow }
      =
    rules
  in
  let rows = List.map (row rules) table.rules in
  let ordered rule statuses =
    if ascending statuses then []
    else refuse file ("" / rule / "statuses") "is not in ascending order"
  in
  let above rule statuses from =
    match List.filter (fun status -> status >= from) statuses with
    | [] -> []
    | covered ->
        refuse file
          ("" / rule / "statusFrom")
          "is %d, and %s names %s, which it covers" from
          ("" / rule / "statuses")
          (String.concat ", " (List.map string_of_int covered))
  in
  let disagreeing =
    List.concat
      (List.mapi
         (fun index row ->
           if row.says = row.sets then []
           else
             refuse cases
               ("" / "rules" / string_of_int index / "retries")
               "is %b, and %s's %s set says %b" row.says file row.rule row.sets)
         rows)
  in
  let reached rule pointer status =
    if
      List.exists
        (fun row -> row.rule = rule && row.says && row.status = Some status)
        rows
    then []
    else
      refuse file pointer "is %d, and no row of %s's %s rule retries it" status
        cases rule
  in
  let members rule statuses =
    List.concat
      (List.mapi
         (fun index status ->
           reached rule ("" / rule / "statuses" / string_of_int index) status)
         statuses)
  in
  let follow_codes =
    let named =
      match read_json request_failure_code with
      | Some (`Assoc members) -> (
          match List.assoc_opt "x-xynolog-codes" members with
          | Some (`List names) ->
              List.filter_map
                (function `String name -> Some name | _ -> None)
                names
          | _ -> [])
      | _ -> []
    in
    let known =
      match read_json Codes_rules.table with
      | Some codes ->
          List.concat_map
            (fun (name, codes) -> if List.mem name named then codes else [])
            (Codes_rules.vocabularies codes)
      | None -> []
    in
    let place code =
      let rec find index = function
        | [] -> None
        | stated :: rest ->
            if stated = code then Some index else find (index + 1) rest
      in
      find 0 known
    in
    List.concat
      (List.mapi
         (fun index code ->
           if List.mem code known then []
           else
             refuse file
               ("" / "follow" / "codes" / string_of_int index)
               "is %s, which is no code of %s's vocabularies (%s)" code
               request_failure_code (String.concat ", " named))
         follow.codes)
    @ (if ascending (List.filter_map place follow.codes) then []
       else
         refuse file
           ("" / "follow" / "codes")
           "is not in the order %s states its codes" Codes_rules.table)
    @ List.concat
        (List.mapi
           (fun index code ->
             if
               List.exists
                 (fun row ->
                   row.rule = "follow" && row.says && row.code = Some code)
                 rows
             then []
             else
               refuse file
                 ("" / "follow" / "codes" / string_of_int index)
                 "is %s, and no row of %s's follow rule retries it" code cases)
           follow.codes)
    @ List.concat
        (List.mapi
           (fun index row ->
             match row.code with
             | Some code when row.rule = "follow" && not (List.mem code known)
               ->
                 refuse cases
                   ("" / "rules" / string_of_int index / "code")
                   "is %s, which is no code of %s's vocabularies (%s)" code
                   request_failure_code (String.concat ", " named)
             | _ -> [])
           rows)
  in
  ordered "boot" boot.statuses
  @ ordered "job" job.statuses
  @ ordered "transport" transport.statuses
  @ ordered "refresh" refresh.statuses
  @ above "job" job.statuses job.status_from
  @ above "refresh" refresh.statuses refresh.status_from
  @ disagreeing
  @ members "boot" boot.statuses
  @ members "job" job.statuses
  @ reached "job" ("" / "job" / "statusFrom") job.status_from
  @ members "transport" transport.statuses
  @ members "refresh" refresh.statuses
  @ reached "refresh" ("" / "refresh" / "statusFrom") refresh.status_from
  @ follow_codes
