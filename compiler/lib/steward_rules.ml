(* The Steward's tables agree with each other, and with what they take from
   others:

   - each word a rule may use has one row in steward/words.json;
   - the rules (steward/rules.json) are the ones JobRule names, each once;
   - a rule, there or in steward/rule-cases.json, is an implication that can be
     carried out. Each word takes the variables its row says. A variable stands
     for one sort of thing throughout. Each that is in a [not], in [holds], in
     [make] or in [for] is in some part of [where] that is not a [not], so its
     value is always found first. And what is made is what the word of [holds]
     is made by, of the same variables;
   - each case of steward/rule-cases.json asks by a rule there is, and each of
     its own rules, and of steward/rules.json's, asks in one;
   - steward/look-cases.json has every textSource of
     media-types/registry.json, and a last failure of every FailureClass and of
     none, and looks by each of the rules of both tables;
   - each case of steward/pause-cases.json says of each of those rules, once, how
     much it asks for, and the cases have each rule ask for each amount.

   And contract/STEWARD.md, outside the model, shows each rule as [print] has
   it, and nothing else that could be taken for one. It says of each word what
   Lean does (lean/Xynolog/Steward/Words.lean), and so does steward/words.json,
   without the backticks that are for a page. *)

module Rules = Tables.Steward_rules
module Words = Tables.Steward_words
module Cases = Tables.Steward_rule_cases
module Looks = Tables.Steward_look_cases
module Pauses = Tables.Steward_pause_cases

let words_file = "steward/words.json"
let rules_file = "steward/rules.json"
let cases_file = "steward/rule-cases.json"
let looks_file = "steward/look-cases.json"
let pauses_file = "steward/pause-cases.json"
let protocol = "contract/STEWARD.md"
let lean = "lean/Xynolog/Steward/Words.lean"
let applied name of_ = Printf.sprintf "%s(%s)" name (String.concat ", " of_)

(* A rule as it is printed: the implication, in Lean's notation; and beside it,
   under the rule's name, what makes its conclusion so, which is no logic.
   Nobody writes this by hand. *)
let print (rule : Rules.rules_item) =
  (* A name as Lean has one: it takes no hyphen. *)
  let in_lean name =
    match String.split_on_char '-' name with
    | first :: rest ->
        String.concat "" (first :: List.map String.capitalize_ascii rest)
    | [] -> name
  in
  let said word of_ =
    String.concat " " (in_lean (Rules.word_value word) :: of_)
  in
  let variables =
    List.fold_left
      (fun found variable ->
        if List.mem variable found then found else found @ [ variable ])
      []
      (List.concat_map (fun (part : Rules.where_item) -> part.of_) rule.where)
  in
  let kind (make : Rules.make) =
    applied
      (Rules.job_type_value make.job_type)
      (Option.to_list (Option.map Rules.job_yield_value make.yields) @ make.of_)
  in
  let per ms =
    let units =
      [ (86_400_000, "d"); (3_600_000, "h"); (60_000, "min"); (1_000, "s") ]
    in
    match List.find_opt (fun (length, _) -> ms mod length = 0) units with
    | Some (length, unit) -> string_of_int (ms / length) ^ unit
    | None -> string_of_int ms ^ "ms"
  in
  String.concat "\n"
    [
      "```lean";
      Printf.sprintf "def %s : Prop :=" (in_lean rule.name);
      Printf.sprintf "  ∀ %s, %s → %s"
        (String.concat " " variables)
        (String.concat " ∧ "
           (List.map
              (fun (part : Rules.where_item) ->
                (if part.not = None then "" else "¬ ") ^ said part.word part.of_)
              rule.where))
        (said rule.holds.word rule.holds.of_);
      "```";
      "";
      "```";
      rule.name;
      "  make   " ^ kind rule.make;
      "  for    " ^ applied "creator" rule.for_.of_;
      Printf.sprintf "  retry  %d per %s" rule.retry.count
        (per rule.retry.every_ms);
      "```";
    ]

(* The rules of the cases' own, as rules. The two tables have one schema for a
   rule and a type each, so a part or a word that a rule gains is one that this
   doesn't compile without. *)
let own (cases : Cases.t) : Rules.rules_item list =
  let word : Cases.steward_rules_word -> Rules.word = function
    | Resource -> Resource
    | Archived -> Archived
    | Content -> Content
    | Textual -> Textual
    | Text -> Text
  and job_type : Cases.job_type -> Rules.job_type = function
    | Mark -> Mark
    | Yield -> Yield
  and job_yield : Cases.job_yield -> Rules.job_yield = function
    | Resource -> Resource
    | Anchored_text -> Anchored_text
  in
  let where_item ({ not; word = w; of_ } : Cases.steward_rules_where_item) :
      Rules.where_item =
    { not; word = word w; of_ }
  and holds ({ word = w; of_ } : Cases.steward_rules_holds) : Rules.holds =
    { word = word w; of_ }
  and make ({ job_type = j; yields; of_ } : Cases.steward_rules_make) :
      Rules.make =
    { job_type = job_type j; yields = Option.map job_yield yields; of_ }
  and for_ ({ of_ } : Cases.steward_rules_for) : Rules.for_ = { of_ }
  and retry ({ count; every_ms } : Cases.steward_rules_retry) : Rules.retry =
    { count; every_ms }
  in
  List.map
    (fun (rule : Cases.steward_rules_rules_item) : Rules.rules_item ->
      {
        name = rule.name;
        where = List.map where_item rule.where;
        holds = holds rule.holds;
        make = make rule.make;
        for_ = for_ rule.for_;
        retry = retry rule.retry;
      })
    cases.rules

(* What is wrong with [rule], at [pointer] of [file]. *)
let rule_refusals (words : Words.t) file pointer (rule : Rules.rules_item) =
  let found = ref [] in
  let refuse at fmt =
    Printf.ksprintf
      (fun message ->
        found := { Decode.file; pointer = pointer ^ at; message } :: !found)
      fmt
  in
  let predicate word =
    List.find_opt
      (fun (row : Words.predicates_item) ->
        Words.word_value row.word = Rules.word_value word)
      words.predicates
  in
  let sorts of_ = List.map Words.of_item_value of_ in
  let known = Hashtbl.create 4 in
  (* [name], at [at], is said of [of_], which it takes as [taken]. *)
  let said at name taken of_ =
    if List.compare_lengths taken of_ <> 0 then
      refuse (at ^ "/of") "%s is of %d, and takes %d" name (List.length of_)
        (List.length taken)
    else
      List.iteri
        (fun i (variable, sort) ->
          match Hashtbl.find_opt known variable with
          | Some other when other <> sort ->
              refuse
                (Printf.sprintf "%s/of/%d" at i)
                "%s is a %s here, and a %s elsewhere" variable sort other
          | Some _ -> ()
          | None -> Hashtbl.replace known variable sort)
        (List.combine of_ taken)
  in
  let of_a_word at word of_ =
    Option.iter
      (fun (row : Words.predicates_item) ->
        said at (Rules.word_value word) (sorts row.of_) of_)
      (predicate word)
  in
  let part i = Printf.sprintf "/where/%d" i in
  List.iteri
    (fun i (p : Rules.where_item) -> of_a_word (part i) p.word p.of_)
    rule.where;
  of_a_word "/holds" rule.holds.word rule.holds.of_;
  List.iter
    (fun (row : Words.people_item) ->
      said "/for" "creator" (sorts row.of_) rule.for_.of_)
    words.people;
  let bound =
    List.concat_map
      (fun (p : Rules.where_item) -> if p.not = None then p.of_ else [])
      rule.where
  in
  let found_first at of_ =
    List.iteri
      (fun i variable ->
        if not (List.mem variable bound) then
          refuse
            (Printf.sprintf "%s/of/%d" at i)
            "%s is in no part of where that says what it is" variable)
      of_
  in
  List.iteri
    (fun i (p : Rules.where_item) ->
      if p.not <> None then found_first (part i) p.of_)
    rule.where;
  found_first "/holds" rule.holds.of_;
  found_first "/make" rule.make.of_;
  found_first "/for" rule.for_.of_;
  (match Option.bind (predicate rule.holds.word) (fun row -> row.made_by) with
  | None ->
      refuse "/holds/word" "no job makes %s so"
        (Rules.word_value rule.holds.word)
  | Some made_by ->
      let kind job_type yields =
        String.concat "/" (job_type :: Option.to_list yields)
      in
      let made =
        kind
          (Words.job_type_value made_by.job_type)
          (Option.map Words.job_yield_value made_by.yields)
      and asked =
        kind
          (Rules.job_type_value rule.make.job_type)
          (Option.map Rules.job_yield_value rule.make.yields)
      in
      if made <> asked then
        refuse "/make" "%s is made so by a %s job, and not by a %s"
          (Rules.word_value rule.holds.word)
          made asked;
      if rule.make.of_ <> rule.holds.of_ then
        refuse "/make/of" "is of other variables than holds is");
  List.rev !found

let refusals ~(read_json : string -> Yojson.Safe.t option) (words : Words.t)
    (rules : Rules.t) (cases : Cases.t) (pauses : Pauses.t) =
  let at pointer json = Option.bind json (Decode.at_pointer pointer) in
  let text = function Some (`String s) -> Some s | _ -> None in
  let texts = function
    | Some (`List items) -> List.filter_map (fun item -> text (Some item)) items
    | _ -> []
  in
  let list = function Some (`List items) -> items | _ -> [] in
  let component name = read_json (Places.components ^ name ^ ".json") in
  let shown names = "[" ^ String.concat "," names ^ "]" in
  let same a b = List.sort compare a = List.sort compare b in
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let once what pointer rows all =
    if not (same rows all) then
      refuse words_file pointer "the %s are %s, and the words are %s" what
        (shown rows) (shown all)
  in
  once "predicates" "/predicates"
    (List.map
       (fun (row : Words.predicates_item) -> Words.word_value row.word)
       words.predicates)
    (List.map Words.word_value Words.word_all);
  if List.compare_length_with words.people 1 <> 0 then
    refuse words_file "/people" "creator does not have one row";
  let names = List.map (fun (r : Rules.rules_item) -> r.name) rules.rules in
  let named = texts (at "/enum" (component "JobRule")) in
  if not (same names named) then
    refuse rules_file "/rules" "the rules are %s, and JobRule names %s"
      (shown names) (shown named);
  let own = own cases in
  let each file rules =
    List.concat
      (List.mapi
         (fun i rule ->
           rule_refusals words file (Printf.sprintf "/rules/%d" i) rule)
         rules)
  in
  let of_rules = each rules_file rules.rules @ each cases_file own in
  let all = names @ List.map (fun (r : Rules.rules_item) -> r.name) own in
  let asking =
    List.concat_map
      (fun (case : Cases.cases_item) ->
        List.map (fun (lack : Cases.lacks_item) -> lack.rule) case.lacks)
      cases.cases
  in
  if not (same (List.sort_uniq compare asking) all) then
    refuse cases_file "/cases" "the cases ask by %s, and the rules are %s"
      (shown (List.sort_uniq compare asking))
      (shown (List.sort compare all));
  let looks = list (at "/cases" (read_json looks_file)) in
  let sources =
    List.sort_uniq compare
      (List.filter_map
         (fun case -> text (at "/resource/textSource" (Some case)))
         looks)
  in
  let source_words =
    texts (at "/textSource" (read_json "media-types/registry.json"))
  in
  if not (same sources source_words) then
    refuse looks_file "/cases"
      "the cases are of a textSource of %s, and the registry's are %s"
      (shown sources)
      (shown (List.sort compare source_words));
  let classes =
    List.sort_uniq compare
      (List.concat_map
         (fun case ->
           List.filter_map
             (fun event ->
               let event = Some event in
               if
                 text (at "/event" event) = Some "job:failed"
                 && at "/willRetry" event = Some (`Bool false)
               then
                 Some
                   (Option.value ~default:"none"
                      (text (at "/failureClass" event)))
               else None)
             (list (at "/log" (Some case))))
         looks)
  in
  let class_words = "none" :: texts (at "/enum" (component "FailureClass")) in
  if not (same classes class_words) then
    refuse looks_file "/cases"
      "the cases have a last failure of the class %s, and one is of %s"
      (shown classes)
      (shown (List.sort compare class_words));
  let looked_by =
    List.sort_uniq compare
      (List.filter_map (fun case -> text (at "/rule" (Some case))) looks)
  in
  if not (same looked_by all) then
    refuse looks_file "/cases" "the looks are by %s, and the rules are %s"
      (shown looked_by)
      (shown (List.sort compare all));
  List.iteri
    (fun i (case : Pauses.cases_item) ->
      let said =
        List.map (fun (rule : Pauses.rules_item) -> rule.rule) case.rules
      in
      if not (same said all) then
        refuse pauses_file
          (Printf.sprintf "/cases/%d/rules" i)
          "says how much %s ask for, and the rules are %s" (shown said)
          (shown (List.sort compare all)))
    pauses.cases;
  List.iter
    (fun name ->
      List.iter
        (fun amount ->
          if
            not
              (List.exists
                 (fun (case : Pauses.cases_item) ->
                   List.exists
                     (fun (rule : Pauses.rules_item) ->
                       rule.rule = name && rule.asks_for = amount)
                     case.rules)
                 pauses.cases)
          then
            refuse pauses_file "/cases" "%s asks for %s in none" name
              (Pauses.asks_for_value amount))
        Pauses.asks_for_all)
    all;
  List.rev !found @ of_rules

(* What [page] shows of the rules is each of [rules] as it is printed, and
   nothing else that could be taken for one: no other fenced block, in whatever
   notation, and no implication in its text. *)
let shows_rules (rules : Rules.t) page =
  let refuse = Lean_text.refusal protocol in
  let printed =
    List.map
      (fun (rule : Rules.rules_item) ->
        let text = print rule in
        (rule.name, text, Re.compile (Re.str ("\n" ^ text ^ "\n"))))
      rules.rules
  in
  let rest =
    List.fold_left
      (fun page (_, _, shown) -> Re.replace_string shown ~by:"\n" page)
      page printed
  in
  let fence =
    Re.compile Re.(seq [ start; rep space; alt [ str "```"; str "~~~" ] ])
  and implication = Re.compile Re.(alt [ str " → "; str ": Prop" ]) in
  let _, others =
    List.fold_left
      (fun (fenced, others) line ->
        if Re.execp fence line then (not fenced, others)
        else if fenced || Re.execp implication line then (fenced, line :: others)
        else (fenced, others))
      (false, [])
      (String.split_on_char '\n' rest)
  in
  List.filter_map
    (fun (name, text, shown) ->
      if Re.execp shown page then None
      else
        Some
          (refuse
             (Printf.sprintf "does not show %s as it is printed:\n%s" name text)))
    printed
  @ List.rev_map
      (fun line -> refuse (Printf.sprintf "shows what no rule says: %s" line))
      others

(* The words, as [page] and steward/words.json say them, are as Lean says them in
   [text]. *)
let shows_words (words : Words.t) text page =
  let said =
    List.map
      (fun (written, is) -> (String.split_on_char ' ' written, is))
      (Lean_text.said text)
  in
  let bare text =
    let text = Re.replace_string (Re.compile (Re.char '`')) ~by:"" text in
    String.uncapitalize_ascii
      (if String.ends_with ~suffix:"." text then
         String.sub text 0 (String.length text - 1)
       else text)
  in
  let word name of_ means =
    match List.find_opt (fun (written, _) -> List.hd written = name) said with
    | None ->
        Error (Lean_text.refusal lean (Printf.sprintf "does not say %s" name))
    | Some (_ :: variables, is) when List.compare_lengths variables of_ = 0 ->
        if bare is = bare means then Ok (variables, is)
        else
          Error
            (Lean_text.refusal words_file
               (Printf.sprintf "says of %s %S, and Lean says %S" name means is))
    | Some (written, _) ->
        Error
          (Lean_text.refusal lean
             (Printf.sprintf "says %s of %d, and it takes %d" name
                (List.length written - 1)
                (List.length of_)))
  in
  let row (row : Words.predicates_item) =
    let name = Words.word_value row.word in
    Result.map
      (fun (variables, is) ->
        let made_by (by : Words.made_by) =
          Lean_text.code
            (applied
               (Words.job_type_value by.job_type)
               (Option.to_list (Option.map Words.job_yield_value by.yields)
               @ variables))
        in
        [
          Lean_text.code (String.concat " " (name :: variables));
          is;
          Option.fold ~none:"" ~some:made_by row.made_by;
        ])
      (word name row.of_ row.means)
  and person (row : Words.people_item) =
    Result.map
      (fun (variables, is) ->
        Printf.sprintf "%s is %s."
          (Lean_text.code (applied "creator" variables))
          is)
      (word "creator" row.of_ row.means)
  in
  let refused results =
    List.filter_map
      (function Ok _ -> None | Error refusal -> Some refusal)
      results
  in
  let rows = List.map row words.predicates
  and people = List.map person words.people in
  match refused rows @ refused people with
  | _ :: _ as refusals -> refusals
  | [] ->
      let on_one_line = Re.replace_string (Re.compile (Re.char '\n')) ~by:" " in
      let shown what text page =
        if Re.execp (Re.compile (Re.str text)) page then []
        else
          [
            Lean_text.refusal protocol
              (Printf.sprintf "does not show %s as printed:\n%s" what text);
          ]
      in
      shown "the words"
        (Lean_text.table
           [ "Word"; "Is so when"; "Made so by" ]
           (List.map Result.get_ok rows))
        page
      @ List.concat_map
          (fun person ->
            shown "a person" (Result.get_ok person) (on_one_line page))
          people

(* contract/STEWARD.md, under the repository's [root], shows each of the rules
   and what each of the words is. *)
let contract ~root (words : Words.t) (rules : Rules.t) =
  match (Lean_text.read ~root protocol, Lean_text.read ~root lean) with
  | Ok page, Ok text -> shows_rules rules page @ shows_words words text page
  | page, text ->
      let refusals = function Ok _ -> [] | Error refusals -> refusals in
      refusals page @ refusals text
