(* archivist_contract.exe ROOT: contract/ARCHIVIST.md, under Protocol's ROOT,
   names what the Archivist keeps and answers, as definitions/ writes it, and
   a copy of it that leaves one of them out is refused. *)

let root = Sys.argv.(1)

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let registry = spec.tables.bus_registry

let contract ~root =
  Archivist_rules.contract ~root ~archivist:spec.archivist
    ~table_files:spec.table_files ~modules:Definitions.modules

let prose =
  In_channel.with_open_bin
    (Filename.concat root Archivist_rules.protocol)
    In_channel.input_all

let messages errors = List.map Decode.error_to_string errors

(* A root whose ARCHIVIST.md is [text], and that holds nothing else: the
   Archivist's API and tables are the model's. *)
let rooted text =
  let copied = Filename.temp_dir "archivist" "" in
  Sys.mkdir (Filename.concat copied "contract") 0o755;
  Option.iter
    (fun text ->
      Out_channel.with_open_bin
        (Filename.concat copied Archivist_rules.protocol) (fun out ->
          Out_channel.output_string out text))
    text;
  copied

let without term = Re.replace_string (Re.compile (Re.str term)) ~by:"" prose

let refused ~why text registry expected =
  let found = messages (contract ~root:(rooted text) registry) in
  if not (List.mem ("contract/ARCHIVIST.md: /: " ^ expected) found) then (
    Printf.eprintf
      "An ARCHIVIST.md that %s was not refused with:\n  %s\nbut with:\n" why
      expected;
    List.iter (Printf.eprintf "  %s\n") found;
    exit 1)

let persisted =
  List.find_map
    (fun (c : Tables.Bus_registry.channels_item) ->
      match c with Stored_event { channel; _ } -> Some channel | _ -> None)
    registry.channels
  |> Option.get

let () =
  (match messages (contract ~root registry) with
  | [] -> ()
  | found ->
      prerr_endline "Protocol's ARCHIVIST.md is refused:";
      List.iter prerr_endline found;
      exit 1);
  refused ~why:"is missing" None registry "is missing";
  refused ~why:"leaves out a record schema"
    (Some (without "ResourceAnnotations"))
    registry "does not name the schema ResourceAnnotations";
  refused ~why:"leaves out the configuration"
    (Some (without "ArchivistConfig"))
    registry "does not name the schema ArchivistConfig";
  refused ~why:"leaves out the shard table's module"
    (Some (without "definitions/tables/archivist/shard_cases.ml"))
    registry
    "does not name the table's module \
     definitions/tables/archivist/shard_cases.ml";
  refused ~why:"leaves out the layout table's module"
    (Some (without "definitions/tables/archivist/layout.ml"))
    registry
    "does not name the table's module definitions/tables/archivist/layout.ml";
  refused ~why:"leaves out the module of the table of derived files"
    (Some (without "definitions/tables/archivist/derived.ml"))
    registry
    "does not name the table's module definitions/tables/archivist/derived.ml";
  refused ~why:"leaves out the module of the example of a knowledge base"
    (Some (without "definitions/tables/archivist/example_cases.ml"))
    registry
    "does not name the table's module \
     definitions/tables/archivist/example_cases.ml";
  refused ~why:"leaves out a persisted event"
    (Some (without ("`" ^ persisted ^ "`")))
    registry
    ("does not name the persisted event `" ^ persisted ^ "`");
  refused ~why:"leaves out a route"
    (Some (without "`/health`"))
    registry "does not name the route `/health`";
  refused ~why:"is read against a registry with no persisted event" (Some prose)
    { registry with channels = [] }
    "is read against a bus registry that names no persisted event: the check \
     has lost what it reads";
  print_endline
    "ARCHIVIST.md names every record schema, the configuration, every table of \
     archivist/ by its module, every persisted event and every Archivist \
     route, and a copy that leaves one out is refused"
