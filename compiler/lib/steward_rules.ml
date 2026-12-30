(* The Steward's tables agree with each other, and with what they take from
   others:

   - each fact has one row in steward/words.json;
   - each definition, there or in steward/rule-cases.json, is of a word that is
     no fact, and that nothing before it defines. It is made of facts, and of
     words that are defined before it, so none is made of itself. Each way for
     it to be so is of its own variables;
   - the rules (steward/rules.json) are the ones JobRule names, each once;
   - a rule, there or in steward/rule-cases.json, is an implication that can be
     carried out, and so is each way of a definition. Each word is a fact or is
     defined, and takes the variables its row says, or its definition. A
     variable stands for one sort of thing throughout. Each that is in a [not],
     in what follows, in [make] or in [for] is in some part of [where] that is
     not a [not], so its value is always found first. And what is made is a fact
     that the word of [holds] takes to be so, of the same variables;
   - each case of steward/rule-cases.json asks by a rule there is, and each of
     its own rules, and of steward/rules.json's, asks in one;
   - steward/look-cases.json has every textSource of
     media-types/registry.json, and a last failure of every FailureClass and of
     none, and looks by each of the rules of both tables;
   - each case of steward/pause-cases.json says of each of those rules, once, how
     much it asks for, and the cases have each rule ask for each amount.

   And contract/STEWARD.md, outside the model, shows each definition as [define]
   has it and each rule as [print] does, and nothing else that could be taken
   for one. It says of each word what Lean does (lean/Xynolog/Steward/Words.lean),
   and so does steward/words.json of each fact, without the backticks that are
   for a page. *)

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

(* What each word that may be used takes: the sort of each of its variables.
   That is not known of a definition that is refused for it. *)
type vocabulary = (string * string list option) list

let facts (words : Words.t) : vocabulary =
  List.map
    (fun (row : Words.facts_item) ->
      (Words.word_value row.word, Some (List.map Words.of_item_value row.of_)))
    words.facts

(* The sort of each variable that [parts] are of, as the first that says it
   does. *)
let sorts (vocabulary : vocabulary) (parts : Rules.steward_rule_part list) =
  List.concat_map
    (fun (part : Rules.steward_rule_part) ->
      match List.assoc_opt part.word vocabulary with
      | Some (Some taken) when List.compare_lengths taken part.of_ = 0 ->
          List.combine part.of_ taken
      | _ -> [])
    parts

(* [vocabulary], with what each of [definitions] takes. *)
let with_defined vocabulary (definitions : Rules.definitions_item list) =
  List.fold_left
    (fun vocabulary (d : Rules.definitions_item) ->
      let known =
        sorts vocabulary
          (List.concat_map (fun (way : Rules.ways_item) -> way.where) d.ways)
      in
      let taken = List.map (fun v -> List.assoc_opt v known) d.of_ in
      ( d.word,
        if List.mem None taken then None
        else Some (List.filter_map Fun.id taken) )
      :: vocabulary)
    vocabulary definitions

(* A name as Lean has one: it takes no hyphen. *)
let in_lean name =
  match String.split_on_char '-' name with
  | first :: rest ->
      String.concat "" (first :: List.map String.capitalize_ascii rest)
  | [] -> name

let said word of_ = String.concat " " (in_lean word :: of_)

(* That [holds] is so of [variables] wherever all of [where] is, in Lean's
   notation. *)
let implication variables (where : Rules.steward_rule_part list) holds =
  Printf.sprintf "∀ %s, %s → %s"
    (String.concat " " variables)
    (String.concat " ∧ "
       (List.map
          (fun (part : Rules.steward_rule_part) ->
            (if part.not = None then "" else "¬ ") ^ said part.word part.of_)
          where))
    holds

(* A definition as it is printed, in Lean's notation: each way for the word to be
   so is an implication, and nothing else makes it so. [vocabulary] has what it
   takes. Nobody writes this by hand. *)
let define (vocabulary : vocabulary) (d : Rules.definitions_item) =
  let type_ = function
    | "resource" -> "String"
    | sort -> String.capitalize_ascii sort
  in
  let taken = Option.value ~default:[] (List.assoc d.word vocabulary) in
  String.concat "\n"
    ([
       "```lean";
       Printf.sprintf "inductive %s : %s" (in_lean d.word)
         (String.concat " → " (List.map type_ taken @ [ "Prop" ]));
     ]
    @ List.map
        (fun (way : Rules.ways_item) ->
          Printf.sprintf "  | %s : %s" (in_lean way.name)
            (implication d.of_ way.where (said d.word d.of_)))
        d.ways
    @ [ "```" ])

(* A rule as it is printed: the implication, in Lean's notation; and beside it,
   under the rule's name, what makes its conclusion so, which is no logic.
   Nobody writes this by hand. *)
let print (rule : Rules.rules_item) =
  let variables =
    List.fold_left
      (fun found variable ->
        if List.mem variable found then found else found @ [ variable ])
      []
      (List.concat_map
         (fun (part : Rules.steward_rule_part) -> part.of_)
         rule.where)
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
      "  "
      ^ implication variables rule.where (said rule.holds.word rule.holds.of_);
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

(* The definitions and the rules of the cases' own, as those of
   steward/rules.json. The two tables have one schema for each and a type each,
   so a part that one gains is one that this doesn't compile without. *)
let part ({ not; word; of_ } : Cases.steward_rule_part) :
    Rules.steward_rule_part =
  { not; word; of_ }

let own_definitions (cases : Cases.t) : Rules.definitions_item list =
  let way ({ name; where } : Cases.steward_rules_ways_item) : Rules.ways_item =
    { name; where = List.map part where }
  in
  List.map
    (fun ({ word; of_; ways } : Cases.steward_rules_definitions_item) :
         Rules.definitions_item -> { word; of_; ways = List.map way ways })
    cases.definitions

let own (cases : Cases.t) : Rules.rules_item list =
  let job_type : Cases.job_type -> Rules.job_type = function
    | Mark -> Mark
    | Yield -> Yield
  and job_yield : Cases.job_yield -> Rules.job_yield = function
    | Resource -> Resource
    | Anchored_text -> Anchored_text
  in
  let holds ({ word; of_ } : Cases.steward_rules_holds) : Rules.holds =
    { word; of_ }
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
        where = List.map part rule.where;
        holds = holds rule.holds;
        make = make rule.make;
        for_ = for_ rule.for_;
        retry = retry rule.retry;
      })
    cases.rules

(* A word that follows from others: where it is stated, what it is called, what
   it takes, where that is known, and what it is said of. *)
type conclusion = {
  at : string;
  name : string;
  taken : string list option;
  of_ : string list;
}

(* Whether [concluded] follows from [where] in a way that can be carried out:
   what is wrong with that goes to [refuse], by where it is. *)
let carried_out ~refuse (vocabulary : vocabulary)
    (where : Rules.steward_rule_part list) concluded =
  let known = Hashtbl.create 4 in
  let said { at; name; taken; of_ } =
    match taken with
    | None -> ()
    | Some taken when List.compare_lengths taken of_ <> 0 ->
        refuse (at ^ "/of")
          (Printf.sprintf "%s is of %d, and takes %d" name (List.length of_)
             (List.length taken))
    | Some taken ->
        List.iteri
          (fun i (variable, sort) ->
            match Hashtbl.find_opt known variable with
            | Some other when other <> sort ->
                refuse
                  (Printf.sprintf "%s/of/%d" at i)
                  (Printf.sprintf "%s is a %s here, and a %s elsewhere" variable
                     sort other)
            | Some _ -> ()
            | None -> Hashtbl.replace known variable sort)
          (List.combine of_ taken)
  in
  let part i = Printf.sprintf "/where/%d" i in
  List.iteri
    (fun i (p : Rules.steward_rule_part) ->
      match List.assoc_opt p.word vocabulary with
      | Some taken -> said { at = part i; name = p.word; taken; of_ = p.of_ }
      | None ->
          refuse
            (part i ^ "/word")
            (p.word ^ " is no fact, and nothing before this defines it"))
    where;
  List.iter said concluded;
  let bound =
    List.concat_map
      (fun (p : Rules.steward_rule_part) -> if p.not = None then p.of_ else [])
      where
  in
  let found_first at =
    List.iteri (fun i variable ->
        if not (List.mem variable bound) then
          refuse
            (Printf.sprintf "%s/of/%d" at i)
            (variable ^ " is in no part of where that says what it is"))
  in
  List.iteri
    (fun i (p : Rules.steward_rule_part) ->
      if p.not <> None then found_first (part i) p.of_)
    where;
  List.iter (fun { at; of_; _ } -> found_first at of_) concluded

(* What is wrong with [definition], at [pointer] of [file], which may use the
   words of [vocabulary]. *)
let definition_refusals (vocabulary : vocabulary) file pointer
    (definition : Rules.definitions_item) =
  let found = ref [] in
  let refuse at message =
    found := { Decode.file; pointer = pointer ^ at; message } :: !found
  in
  if List.mem_assoc definition.word vocabulary then
    refuse "/word" (definition.word ^ " is a fact, or is defined before this");
  let twice names =
    List.length (List.sort_uniq compare names) <> List.length names
  in
  if twice definition.of_ then refuse "/of" "has a variable twice";
  if twice (List.map (fun (w : Rules.ways_item) -> w.name) definition.ways) then
    refuse "/ways" "has two ways of one name";
  let taken =
    List.assoc definition.word (with_defined vocabulary [ definition ])
  in
  List.iteri
    (fun i (way : Rules.ways_item) ->
      let refuse at = refuse (Printf.sprintf "/ways/%d%s" i at) in
      carried_out ~refuse vocabulary way.where
        [ { at = ""; name = definition.word; taken; of_ = definition.of_ } ];
      List.iteri
        (fun j (part : Rules.steward_rule_part) ->
          List.iteri
            (fun k variable ->
              if not (List.mem variable definition.of_) then
                refuse
                  (Printf.sprintf "/where/%d/of/%d" j k)
                  (Printf.sprintf "%s is of no %s" definition.word variable))
            part.of_)
        way.where)
    definition.ways;
  List.rev !found

(* The facts that [word], said of [of_], takes to be so, in any way for it to be:
   itself, where it is one. [defined] has the definitions, the last first. *)
let rec taken_to_be_so (defined : Rules.definitions_item list) word of_ =
  match defined with
  | [] -> [ (word, of_) ]
  | d :: before when d.word = word ->
      let given = List.combine d.of_ of_ in
      List.concat_map
        (fun (way : Rules.ways_item) ->
          List.concat_map
            (fun (part : Rules.steward_rule_part) ->
              if part.not <> None then []
              else
                taken_to_be_so before part.word
                  (List.map (fun v -> List.assoc v given) part.of_))
            way.where)
        d.ways
  | _ :: before -> taken_to_be_so before word of_

(* What is wrong with [rule], at [pointer] of [file], whose words are facts or are
   what [definitions] define, and these are right. *)
let rule_refusals (words : Words.t) (definitions : Rules.definitions_item list)
    file pointer (rule : Rules.rules_item) =
  let found = ref [] in
  let refuse at message =
    found := { Decode.file; pointer = pointer ^ at; message } :: !found
  in
  let vocabulary = with_defined (facts words) definitions in
  let holds = rule.holds.word in
  let taken = List.assoc_opt holds vocabulary in
  if taken = None then
    refuse "/holds/word" (holds ^ " is no fact, and nothing defines it");
  carried_out ~refuse vocabulary rule.where
    ({
       at = "/holds";
       name = holds;
       taken = Option.join taken;
       of_ = rule.holds.of_;
     }
    :: { at = "/make"; name = "make"; taken = None; of_ = rule.make.of_ }
    :: List.map
         (fun (row : Words.people_item) ->
           {
             at = "/for";
             name = "creator";
             taken = Some (List.map Words.of_item_value row.of_);
             of_ = rule.for_.of_;
           })
         words.people);
  (* Of a rule that is wrong already, what its job makes so says nothing. *)
  (if !found = [] then
     let kind job_type yields =
       String.concat "/" (job_type :: Option.to_list yields)
     in
     let made =
       List.filter_map
         (fun (fact, of_) ->
           Option.bind
             (List.find_opt
                (fun (row : Words.facts_item) ->
                  Words.word_value row.word = fact)
                words.facts)
             (fun row ->
               Option.map
                 (fun (by : Words.made_by) ->
                   ( kind
                       (Words.job_type_value by.job_type)
                       (Option.map Words.job_yield_value by.yields),
                     of_ ))
                 row.made_by))
         (taken_to_be_so (List.rev definitions) holds rule.holds.of_)
     and asked =
       kind
         (Rules.job_type_value rule.make.job_type)
         (Option.map Rules.job_yield_value rule.make.yields)
     in
     if made = [] then
       refuse "/holds/word" (Printf.sprintf "no job makes %s so" holds)
     else if not (List.mem_assoc asked made) then
       refuse "/make"
         (Printf.sprintf "%s is made so by a %s job, and not by a %s" holds
            (String.concat " or " (List.sort_uniq compare (List.map fst made)))
            asked)
     else if not (List.mem (asked, rule.make.of_) made) then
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
  let rows = List.map fst (facts words)
  and all = List.map Words.word_value Words.word_all in
  if not (same rows all) then
    refuse words_file "/facts" "the rows are of %s, and the facts are %s"
      (shown rows) (shown all);
  if List.compare_length_with words.people 1 <> 0 then
    refuse words_file "/people" "creator does not have one row";
  let names = List.map (fun (r : Rules.rules_item) -> r.name) rules.rules in
  let named = texts (at "/enum" (component "JobRule")) in
  if not (same names named) then
    refuse rules_file "/rules" "the rules are %s, and JobRule names %s"
      (shown names) (shown named);
  let own = own cases and own_definitions = own_definitions cases in
  let each file refusals member items =
    List.concat
      (List.mapi
         (fun i -> refusals i file (Printf.sprintf "/%s/%d" member i))
         items)
  in
  let defined before file definitions =
    each file
      (fun i ->
        definition_refusals
          (with_defined (facts words)
             (before @ List.filteri (fun j _ -> j < i) definitions)))
      "definitions" definitions
  and ruled definitions file =
    each file (fun _ -> rule_refusals words definitions) "rules"
  in
  let of_definitions =
    defined [] rules_file rules.definitions
    @ defined rules.definitions cases_file own_definitions
  in
  (* A rule goes by the definitions, so it is asked once these are right. *)
  let of_rules =
    if of_definitions <> [] then of_definitions
    else
      ruled rules.definitions rules_file rules.rules
      @ ruled (rules.definitions @ own_definitions) cases_file own
  in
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

(* What [page] shows of the rules, and of the words that are defined, is each of
   them as it is printed, and nothing else that could be taken for one: no other
   fenced block, in whatever notation, and no implication in its text. *)
let shows_rules (words : Words.t) (rules : Rules.t) page =
  let refuse = Lean_text.refusal protocol in
  let printed =
    let vocabulary = with_defined (facts words) rules.definitions in
    List.map
      (fun (name, text) ->
        (name, text, Re.compile (Re.str ("\n" ^ text ^ "\n"))))
      (List.map
         (fun (d : Rules.definitions_item) -> (d.word, define vocabulary d))
         rules.definitions
      @ List.map
          (fun (rule : Rules.rules_item) -> (rule.name, print rule))
          rules.rules)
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

(* The words, as [page] says them, and the facts, as steward/words.json does, are
   as Lean says them in [text]. *)
let shows_words (words : Words.t) (rules : Rules.t) text page =
  let said_of = said in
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
  (* [name], which is of as many as [of_], as Lean writes it, and what it says. *)
  let word name of_ =
    match
      List.find_opt (fun (written, _) -> List.hd written = in_lean name) said
    with
    | None ->
        Error (Lean_text.refusal lean (Printf.sprintf "does not say %s" name))
    | Some (_ :: variables, is) when List.compare_lengths variables of_ = 0 ->
        Ok (variables, is)
    | Some (written, _) ->
        Error
          (Lean_text.refusal lean
             (Printf.sprintf "says %s of %d, and it takes %d" name
                (List.length written - 1)
                (List.length of_)))
  in
  (* The same, where steward/words.json [means] that too. *)
  let row_of name of_ means =
    Result.bind (word name of_) (fun (variables, is) ->
        if bare is = bare means then Ok (variables, is)
        else
          Error
            (Lean_text.refusal words_file
               (Printf.sprintf "says of %s %S, and Lean says %S" name means is)))
  in
  let fact (row : Words.facts_item) =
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
          Lean_text.code (said_of name variables);
          is;
          Option.fold ~none:"" ~some:made_by row.made_by;
        ])
      (row_of name row.of_ row.means)
  and defined (d : Rules.definitions_item) =
    Result.map
      (fun (variables, is) -> [ Lean_text.code (said_of d.word variables); is ])
      (word d.word d.of_)
  and person (row : Words.people_item) =
    Result.map
      (fun (variables, is) ->
        Printf.sprintf "%s is %s."
          (Lean_text.code (applied "creator" variables))
          is)
      (row_of "creator" row.of_ row.means)
  in
  let refused results =
    List.filter_map
      (function Ok _ -> None | Error refusal -> Some refusal)
      results
  in
  let facts = List.map fact words.facts
  and defined = List.map defined rules.definitions
  and people = List.map person words.people in
  match refused facts @ refused defined @ refused people with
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
      let table what headings rows =
        shown what (Lean_text.table headings (List.map Result.get_ok rows)) page
      in
      table "the facts" [ "Fact"; "Is so when"; "Made so by" ] facts
      @ table "the words that are defined"
          [ "Defined word"; "Is so when" ]
          defined
      @ List.concat_map
          (fun person ->
            shown "a person" (Result.get_ok person) (on_one_line page))
          people

(* contract/STEWARD.md, under the repository's [root], shows each of the rules
   and of the definitions, and what each of the words is. *)
let contract ~root (words : Words.t) (rules : Rules.t) =
  match (Lean_text.read ~root protocol, Lean_text.read ~root lean) with
  | Ok page, Ok text ->
      shows_rules words rules page @ shows_words words rules text page
  | page, text ->
      let refusals = function Ok _ -> [] | Error refusals -> refusals in
      refusals page @ refusals text
