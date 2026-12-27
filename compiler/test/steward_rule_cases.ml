(* The rules, carried out as STEWARD.md § The rules says and by nothing of
   their names, lack in each case of steward/rule-cases.json the jobs it says:
   those of steward/rules.json, and the case table's own beside them. *)

module Rules = Tables.Steward_rules
module Words = Tables.Steward_words
module Cases = Tables.Steward_rule_cases
module Media = Tables.Media_types_registry
module Sources = Tables.Media_types_cases

let tables =
  match Definitions.spec with
  | Ok spec -> spec.tables
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

(* What a variable stands for. *)
type value = R of string | C of { media_type : string; checksum : string }

(* A media type, without its parameters and in lower case. *)
let bare media_type =
  List.hd (String.split_on_char ';' media_type)
  |> String.trim |> String.lowercase_ascii

let text_source media_type =
  match
    List.find_opt
      (fun (row : Media.media_types_item) -> row.media_type = media_type)
      tables.media_types_registry.media_types
  with
  | Some row -> row.text_source
  | None when String.starts_with ~prefix:"text/" media_type -> "decode"
  | None -> "none"

let content (r : Cases.record_item) =
  Option.map
    (fun (d : Cases.display) ->
      C { media_type = bare d.media_type; checksum = d.checksum })
    r.display

(* What a word is so of, in [record], each once: [textual] is so once of the
   same bytes in two resources. *)
let so_of (record : Cases.record_item list) (word : Rules.word) =
  let each f = List.concat_map f record in
  let contents f =
    each (fun r ->
        match content r with
        | Some (C c as value) -> f r c.media_type c.checksum value
        | Some (R _) | None -> [])
  in
  List.sort_uniq compare
  @@
  match word with
  | Resource -> each (fun r -> [ [ R r.resource_id ] ])
  | Archived ->
      each (fun r -> if r.archived then [ [ R r.resource_id ] ] else [])
  | Content -> contents (fun r _ _ c -> [ [ R r.resource_id; c ] ])
  | Textual ->
      contents (fun _ media_type _ c ->
          match text_source media_type with
          | "decode" | "derived" -> [ [ c ] ]
          | _ -> [])
  | Text ->
      contents (fun r media_type checksum c ->
          if text_source media_type = "decode" || List.mem checksum r.texts then
            [ [ R r.resource_id; c ] ]
          else [])

(* The ways to give [of_] values, beside those [bound] has, that make it
   [values]. *)
let matched bound of_ values =
  List.fold_left2
    (fun bound variable value ->
      Option.bind bound (fun bound ->
          match List.assoc_opt variable bound with
          | None -> Some ((variable, value) :: bound)
          | Some other -> if other = value then Some bound else None))
    (Some bound) of_ values

let values bound of_ = List.map (fun variable -> List.assoc variable bound) of_

(* What [rule] lacks in [record]: whom each job is for, and the job. *)
let lacking record (rule : Rules.rules_item) =
  let denied, stated =
    List.partition (fun (p : Rules.where_item) -> p.not <> None) rule.where
  in
  let so word bound of_ = List.mem (values bound of_) (so_of record word) in
  let cases =
    List.fold_left
      (fun found (p : Rules.where_item) ->
        List.concat_map
          (fun bound ->
            List.filter_map (matched bound p.of_) (so_of record p.word))
          found)
      [ [] ] stated
    |> List.filter (fun bound ->
        not
          (List.exists
             (fun (p : Rules.where_item) -> so p.word bound p.of_)
             denied))
    |> List.filter (fun bound -> not (so rule.holds.word bound rule.holds.of_))
  in
  List.map
    (fun bound ->
      let requester =
        match values bound rule.for_.of_ with
        | [ R id ] ->
            (List.find
               (fun (r : Cases.record_item) -> r.resource_id = id)
               record)
              .creator
        | _ -> failwith "creator is of a resource"
      in
      let content, job =
        match
          (rule.make.job_type, rule.make.yields, values bound rule.make.of_)
        with
        | Yield, Some Anchored_text, [ R id; C c ] ->
            ( c.checksum,
              `Assoc
                [
                  ("jobType", `String "yield");
                  ("resourceId", `String id);
                  ( "params",
                    `Assoc
                      [
                        ("yields", `String "anchored-text");
                        ("mediaType", `String c.media_type);
                      ] );
                ] )
        | _ -> failwith "no word is made so by such a job"
      in
      (rule.name, requester, content, job))
    cases

let shown jobs =
  List.map
    (fun (rule, requester, content, job) ->
      Printf.sprintf "%s, for %s, of %s: %s" rule requester content
        (Yojson.Safe.to_string (Yojson.Safe.sort job)))
    jobs
  |> List.sort compare

let failures = ref 0

let held rules (case : Cases.cases_item) =
  let expected =
    shown
      (List.map
         (fun (lack : Cases.lacks_item) ->
           (lack.rule, lack.requester, lack.content_checksum, lack.job))
         case.lacks)
  and found = shown (List.concat_map (lacking case.record) rules) in
  if found <> expected then (
    incr failures;
    Printf.eprintf "%s:\n  the case says\n    %s\n  the rules lack\n    %s\n"
      case.why
      (String.concat "\n    " expected)
      (String.concat "\n    " found))

let () =
  let table = tables.steward_rule_cases in
  let rules = tables.steward_rules.rules @ Steward_rules.own table in
  List.iter (held rules) table.cases;
  (* What [Textual] and [Text] go by is what every SDK reads of a type. *)
  List.iter
    (fun (case : Sources.text_source_item) ->
      if text_source (bare case.format) <> case.text_source then (
        incr failures;
        Printf.eprintf "%s:\n  %s is %s here, and %s to an SDK\n" case.why
          case.format
          (text_source (bare case.format))
          case.text_source))
    tables.media_types_cases.text_source;
  (* A rule is the same whatever the order of its parts, and of the rules. *)
  let turned =
    List.rev_map
      (fun (rule : Rules.rules_item) ->
        { rule with where = List.rev rule.where })
      rules
  in
  List.iter (held turned) table.cases;
  if !failures > 0 then exit 1;
  Printf.printf "%d rules lack in %d cases what each says\n" (List.length rules)
    (List.length table.cases)
