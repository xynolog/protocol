(* steward_contract.exe ROOT: contract/STEWARD.md, under Protocol's ROOT, shows
   each rule as it is printed from definitions/, and a copy of it that shows
   one otherwise, or one there is not, however it is written, is refused. *)

let root = Sys.argv.(1)

let tables =
  match Definitions.spec with
  | Ok spec -> spec.tables
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let rules = tables.steward_rules

let prose =
  In_channel.with_open_bin
    (Filename.concat root Steward_rules.protocol)
    In_channel.input_all

let messages ~root =
  List.map Decode.error_to_string (Steward_rules.contract ~root rules)

(* A root whose STEWARD.md is [text], and that holds nothing else. *)
let rooted text =
  let copied = Filename.temp_dir "steward" "" in
  Sys.mkdir (Filename.concat copied "contract") 0o755;
  Option.iter
    (fun text ->
      Out_channel.with_open_bin (Filename.concat copied Steward_rules.protocol)
        (fun out -> Out_channel.output_string out text))
    text;
  copied

let refused ~why text expected =
  let found = messages ~root:(rooted text) in
  if not (List.mem ("contract/STEWARD.md: /: " ^ expected) found) then (
    Printf.eprintf
      "A STEWARD.md that %s was not refused with:\n  %s\nbut with:\n" why
      expected;
    List.iter (Printf.eprintf "  %s\n") found;
    exit 1)

let changed term by =
  let term = Re.compile (Re.str term) in
  if not (Re.execp term prose) then
    failwith "STEWARD.md has nothing to change here";
  Some (Re.replace_string term ~by prose)

let printed =
  "```lean\n\
   def resourceText : Prop :=\n\
  \  ∀ r c, resource r ∧ ¬ archived r ∧ content r c ∧ textual c → text r c\n\
   ```\n\n\
   ```\n\
   resource-text\n\
  \  make   yield(anchored-text, r, c)\n\
  \  for    creator(r)\n\
  \  retry  3 per 1d\n\
   ```"

(* The cases' own, which is in no contract page. *)
let printed_of_the_cases =
  "```lean\n\
   def archivedText : Prop :=\n\
  \  ∀ b x, textual b ∧ content x b ∧ archived x ∧ resource x → text x b\n\
   ```\n\n\
   ```\n\
   archived-text\n\
  \  make   yield(anchored-text, x, b)\n\
  \  for    creator(x)\n\
  \  retry  2 per 1h\n\
   ```"

let () =
  (match
     List.map Steward_rules.print
       (rules.rules @ Steward_rules.own tables.steward_rule_cases)
   with
  | found when found = [ printed; printed_of_the_cases ] -> ()
  | found ->
      prerr_endline "The rules are printed as:";
      List.iter prerr_endline found;
      exit 1);
  (match messages ~root with
  | [] -> ()
  | found ->
      prerr_endline "Protocol's STEWARD.md is refused:";
      List.iter prerr_endline found;
      exit 1);
  let not_shown = "does not show resource-text as it is printed:\n" ^ printed in
  refused ~why:"is missing" None "is missing";
  refused ~why:"shows a rule with another count"
    (changed "3 per 1d" "4 per 1d")
    not_shown;
  refused ~why:"shows a rule without one of its parts"
    (changed " ∧ ¬ archived r" "")
    not_shown;
  let planted ~why text line =
    refused ~why
      (Some (prose ^ "\n" ^ text ^ "\n"))
      ("shows what no rule says: " ^ line)
  in
  planted ~why:"shows a rule there is not"
    "```lean\ndef archivedText : Prop :=\n  ∀ r c, archived r → text r c\n```"
    "  ∀ r c, archived r → text r c";
  planted ~why:"shows a rule there is not, by the name of one there is"
    "```lean\ndef resourceText : Prop :=\n  ∀ r c, archived r → text r c\n```"
    "def resourceText : Prop :=";
  planted ~why:"shows a rule there is not, broken over lines"
    "```lean\n\
     def archivedText : Prop :=\n\
    \  ∀ r c, archived r →\n\
    \    text r c\n\
     ```"
    "  ∀ r c, archived r →";
  planted ~why:"shows a rule there is not, in other signs"
    "```\n  archived(r)  ⇒  text(r, c)\n```" "  archived(r)  ⇒  text(r, c)";
  planted ~why:"shows a rule there is not, in a line of its text"
    "So `archived r → text r c` holds." "So `archived r → text r c` holds.";
  planted ~why:"says beside a rule what it does not say"
    "```\nresource-text\n  retry  4 per 1d\n```" "  retry  4 per 1d";
  print_endline
    "STEWARD.md shows every rule as it is printed, and a copy that shows one \
     otherwise is refused"
