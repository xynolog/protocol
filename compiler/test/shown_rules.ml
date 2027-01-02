(* shown_rules.exe ROOT: contract/ARCHIVIST.md, under Protocol's ROOT, shows what
   lean/ says of what each event changes and of what the Archivist accepts; and a
   copy of the two in which either says something the other does not is
   refused. *)

module Rules = Xynolog_protocol.Shown_rules

let mark = Xynolog_protocol.Lean_text.mark Rules.protocol
let root = Sys.argv.(1)

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let registry = spec.tables.bus_registry
let schema_at = Spec.schema_at spec
let messages = spec.tables.archivist_messages
let contract ~root = Rules.contract ~root ~schema_at registry messages
let resource = Rules.module_ Resource
let accepts = Rules.accepts Conversation
let made = List.nth Rules.proofs 1
let numbers = List.hd Rules.of_every_log

let text file =
  In_channel.with_open_bin (Filename.concat root file) In_channel.input_all

(* Protocol, of the files that are read here, with [file] as [change] has it:
   none, where that is none. *)
let refusals file change =
  let copied = Filename.temp_dir "shown-rules" "" in
  let rec directory path =
    if not (Sys.file_exists path) then (
      directory (Filename.dirname path);
      Sys.mkdir path 0o755)
  in
  List.iter
    (fun name ->
      Option.iter
        (fun text ->
          let path = Filename.concat copied name in
          directory (Filename.dirname path);
          Out_channel.with_open_bin path (fun out ->
              Out_channel.output_string out text))
        (if name = file then change (text name) else Some (text name)))
    (Rules.protocol :: Rules.files registry);
  List.map Decode.error_to_string (contract ~root:copied)

let fail fmt =
  Printf.ksprintf
    (fun why ->
      prerr_endline why;
      exit 1)
    fmt

let refused ~why file change expected =
  let found = refusals file change in
  if not (List.exists (String.starts_with ~prefix:expected) found) then
    fail "A %s that %s was not refused with:\n  %s\nbut with:\n  %s" file why
      expected
      (String.concat "\n  " found)

let with_ term by text =
  let term = Re.compile (Re.str term) in
  if not (Re.execp term text) then failwith "there is nothing to change here";
  Some (Re.replace_string ~all:false term ~by text)

let more added text = Some (text ^ added)

let () =
  let page = Rules.protocol ^ ": /: " in
  let otherwise what = page ^ "does not show " ^ what ^ " as printed:"
  and another =
    page
    ^ "shows something in Lean's notation that lean/ does not say, or shows it \
       twice"
  in
  (match contract ~root with
  | [] -> ()
  | found ->
      fail "%s" (String.concat "\n" (List.map Decode.error_to_string found)));
  let archived =
    with_ "resource.archived := true }" "resource.archived := false }"
  and at_its_end = with_ "`l` with `a` at its end." "`l` with `a` first." in
  let of_an_event = "changeResource of " ^ resource
  and of_a_command = "addTurn of " ^ accepts
  and unneeded = with_ "    needOpen run\n" "" in
  refused ~why:"says another thing of an event" resource archived
    (otherwise of_an_event);
  refused ~why:"says another thing of an event" Rules.protocol archived
    (otherwise of_an_event);
  refused ~why:"needs less for a command" accepts unneeded
    (otherwise of_a_command);
  refused ~why:"needs less for a command" Rules.protocol unneeded
    (otherwise of_a_command);
  refused ~why:"says another thing of who asks" Rules.transport
    (with_ "What somebody asks." "What is asked.")
    (otherwise "the types of what is asked");
  refused ~why:"says another thing of a word of what is accepted" accepts
    (with_ "`needOpen run`: The run needs" "`needOpen run`: The run has")
    (otherwise "the words of what is accepted");
  refused ~why:"has another message for a refusal" Rules.protocol
    (with_ "`Run <runId> is over`" "`Run <runId> has ended`")
    (otherwise "the refusals");
  refused ~why:"promises what is not proved" Rules.protocol
    (with_ "begins with a turn.** |" "ends with a turn.** |")
    (otherwise "what is promised");
  refused ~why:"no longer proves what is promised" made
    (with_ "theorem begins_with_a_turn" "theorem begins")
    (otherwise "what is promised");
  refused ~why:"promises of every log what is not proved" Rules.protocol
    (with_ "points at,** or anything else of it but"
       "points at,** or anything else of it, not even")
    (otherwise "what is so of every log");
  refused ~why:"no longer proves what is so of every log" numbers
    (with_ "theorem numbers_rise" "theorem rise")
    (otherwise "what is so of every log");
  refused ~why:"says another thing of an operation" Rules.lists at_its_end
    (otherwise "the operations");
  refused ~why:"says another thing of an operation" Rules.protocol at_its_end
    (otherwise "the operations");
  refused ~why:"says another thing of a word" Rules.words
    (with_ "`orEmpty x`: `x`" "`orEmpty x`: `y`")
    (otherwise "the words");
  refused ~why:"says another thing of a state" resource
    (with_ "/-- `ResourceView`, with" "/-- `ResourceView`, without")
    (otherwise "the types");
  refused ~why:"tells the things of a list apart by another key" resource
    (with_ "(some ·.checksum)" "(some ·.filename)")
    (otherwise "the keys");
  refused ~why:"has a rule of its own" Rules.protocol
    (more "\n```lean\ndef mine : Prop := True\n```\n")
    another;
  (match Rules.printed ~root ~schema_at registry messages with
  | Ok printed ->
      refused ~why:"shows a rule twice" Rules.protocol
        (more ("\n" ^ List.assoc of_an_event printed ^ "\n"))
        another
  | Error _ -> assert false);
  refused ~why:"there is not" resource
    (fun _ -> None)
    (resource ^ ": /: is missing");
  refused ~why:"does not say where what the page shows begins" resource
    (with_ mark "")
    (Printf.sprintf "%s: /: has nothing after %S" resource mark);
  refused ~why:"says twice that what the page shows begins" accepts
    (with_ mark (mark ^ "\n\n" ^ mark))
    (Printf.sprintf "%s: /: has nothing after %S" accepts mark);
  refused ~why:"has a state it says nothing of" resource
    (with_ "-/\nstructure View" "-/\n\nstructure View")
    (resource ^ ": /: has 1 lines that begin \"structure \", and 0 are a row's");
  refused ~why:"has a key written otherwise" resource
    (with_ "⟨(some ·.id)⟩" "⟨fun a => some a.id⟩")
    (resource
   ^ ": /: has 2 lines that begin \"instance : Keyed \", and 1 are a row's");
  print_endline
    "ARCHIVIST.md shows what lean/ says of what each event changes, and of \
     what the Archivist accepts"
