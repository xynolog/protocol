(* control_page.exe ROOT: contract/LAUNCHER-CONTROL.md, under Protocol's ROOT,
   shows what lean/ says of what becomes of a request; and a copy of the two in
   which either says something the other does not is refused. *)

module Page = Xynolog_protocol.Control_page

let root = Sys.argv.(1)

let calls, turns =
  match Page.modules with
  | [ calls; turns ] -> (calls, turns)
  | _ -> assert false

let text file =
  In_channel.with_open_bin (Filename.concat root file) In_channel.input_all

(* What is refused of Protocol with [file] as [change] has it. *)
let refusals file change =
  let copied = Filename.temp_dir "control-page" "" in
  let rec directory path =
    if not (Sys.file_exists path) then (
      directory (Filename.dirname path);
      Sys.mkdir path 0o755)
  in
  List.iter
    (fun name ->
      let path = Filename.concat copied name in
      directory (Filename.dirname path);
      Out_channel.with_open_bin path (fun out ->
          Out_channel.output_string out
            (if name = file then change (text name) else text name)))
    (Page.protocol :: Page.proofs :: Page.modules);
  List.map Decode.error_to_string (Page.contract ~root:copied)

let refused ~why file change expected =
  let found = refusals file change in
  if not (List.exists (String.starts_with ~prefix:expected) found) then (
    Printf.eprintf "A %s that %s was not refused with:\n  %s\nbut with:\n  %s\n"
      file why expected
      (String.concat "\n  " found);
    exit 1)

let with_ term by text =
  let term = Re.compile (Re.str term) in
  if not (Re.execp term text) then failwith "there is nothing to change here";
  Re.replace_string ~all:false term ~by text

let () =
  let page = Page.protocol ^ ": /: " in
  let otherwise what = page ^ "does not show " ^ what ^ " as printed:" in
  (match Page.contract ~root with
  | [] -> ()
  | found ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) found;
      exit 1);
  let of_a_step = "Work.isRunning of " ^ turns in
  let ended = with_ ".answer n .ended" ".answer n (.cancelled true)"
  and first = with_ "in the order the requests came" "in any order" in
  refused ~why:"says another thing of a step" turns ended (otherwise of_a_step);
  refused ~why:"says another thing of a step" Page.protocol ended
    (otherwise of_a_step);
  refused ~why:"says another thing of a request" calls
    (with_ "answered := false }]" "answered := true }]")
    (otherwise ("Calls.inFlight of " ^ calls));
  refused ~why:"says another thing of what is proved" Page.proofs first
    (otherwise "what is proved");
  refused ~why:"says another thing of what is proved" Page.protocol first
    (otherwise "what is proved");
  refused ~why:"has a step of its own" Page.protocol
    (fun text -> text ^ "\n```lean\ndef mine : Prop := True\n```\n")
    (page
   ^ "shows something in Lean's notation that lean/ does not say, or shows it \
      twice");
  print_endline
    "LAUNCHER-CONTROL.md shows what lean/ says of what becomes of a request"
