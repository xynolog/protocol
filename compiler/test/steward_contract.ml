(* steward_contract.exe ROOT: contract/STEWARD.md, under Protocol's ROOT, shows
   each rule as it is printed from definitions/, and a copy of it that shows
   one otherwise, or one there is not, is refused. *)

let root = Sys.argv.(1)

let rules =
  match Definitions.spec with
  | Ok spec -> spec.tables.steward_rules
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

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
  "resource-text\n\
  \  resource(r) ∧ ¬archived(r) ∧ content(r, c) ∧ textual(c)  ⇒  text(r, c)\n\
  \  make   yield(anchored-text, r, c)\n\
  \  for    creator(r)\n\
  \  retry  3 per 1d"

let () =
  (match List.map Steward_rules.print rules.rules with
  | [ text ] when text = printed -> ()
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
    (changed " ∧ ¬archived(r)" "")
    not_shown;
  refused ~why:"shows a rule there is not"
    (Some (prose ^ "\n```\n  archived(r)  ⇒  text(r, c)\n```\n"))
    "shows what no rule says:   archived(r)  ⇒  text(r, c)";
  print_endline
    "STEWARD.md shows every rule as it is printed, and a copy that shows one \
     otherwise is refused"
