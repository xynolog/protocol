(* event_rules.exe ROOT: contract/ARCHIVIST.md, under Protocol's ROOT, shows what
   lean/ says of what each event changes; and a copy of the two in which either
   says something the other does not is refused. *)

module Rules = Xynolog_protocol.Event_rules

let root = Sys.argv.(1)

let registry =
  match Definitions.spec with
  | Ok spec -> spec.tables.bus_registry
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let resource = Rules.module_ Resource

let text file =
  In_channel.with_open_bin (Filename.concat root file) In_channel.input_all

(* Protocol, of the files that are read here, with [file] as [change] has it:
   none, where that is none. *)
let refusals file change =
  let copied = Filename.temp_dir "event-rules" "" in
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
    (Rules.protocol :: Rules.lists :: Rules.words
    :: List.map Rules.module_ (Lean_types.kinds registry));
  List.map Decode.error_to_string (Rules.contract ~root:copied registry)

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
  (match Rules.contract ~root registry with
  | [] -> ()
  | found ->
      fail "%s" (String.concat "\n" (List.map Decode.error_to_string found)));
  let archived =
    with_ "resource.archived := true }" "resource.archived := false }"
  and at_its_end = with_ "`l` with `a` at its end." "`l` with `a` first." in
  refused ~why:"says another thing of an event" resource archived
    (otherwise resource);
  refused ~why:"says another thing of an event" Rules.protocol archived
    (otherwise resource);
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
  (match Rules.printed ~root registry with
  | Ok printed ->
      refused ~why:"shows a rule twice" Rules.protocol
        (more ("\n" ^ List.assoc resource printed ^ "\n"))
        another
  | Error _ -> assert false);
  refused ~why:"there is not" resource
    (fun _ -> None)
    (resource ^ ": /: is missing");
  refused ~why:"does not say where what the page shows begins" resource
    (with_ Rules.mark "")
    (Printf.sprintf "%s: /: has nothing after %S" resource Rules.mark);
  refused ~why:"has a state it says nothing of" resource
    (with_ "-/\nstructure View" "-/\n\nstructure View")
    (resource ^ ": /: has 1 lines that begin \"structure \", and 0 are a row's");
  refused ~why:"has a key written otherwise" resource
    (with_ "⟨(some ·.id)⟩" "⟨fun a => some a.id⟩")
    (resource
   ^ ": /: has 2 lines that begin \"instance : Keyed \", and 1 are a row's");
  print_endline "ARCHIVIST.md shows what lean/ says of what each event changes"
