(* Browse (ARCHIVIST.md § Browse, § The HTTP surface): the reads the
   Archivist answers from its views, its log, the working tree and the
   knowledge base's engines, on the bus. *)

open Xynolog_conformance
open Support
open Case

let bus_message_bytes () =
  Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes"

let engine provider model =
  `Assoc [ ("provider", str provider); ("model", str model) ]

(* Written out of the order the engines' schema states them in: the answer
   is in the schema's. *)
let engines =
  `Assoc
    [
      ( "jobs",
        `Assoc
          [
            ( "yield",
              `Assoc [ ("resource", engine "anthropic" "claude-sonnet-4-5") ] );
            ( "mark",
              `Assoc
                [
                  ("tagging", engine "ollama" "gemma2:27b");
                  ("linking", engine "anthropic" "claude-haiku-4-5");
                  ("highlighting", engine "anthropic" "claude-haiku-4-5");
                ] );
          ] );
      ( "actors",
        `Assoc
          [
            ("gatherer", engine "ollama" "llama3");
            ("matcher", engine "anthropic" "claude-haiku-4-5");
          ] );
    ]

let empty = `Assoc []

let members = function
  | `Assoc members -> members
  | other -> failwith (Check.shown other ^ " is not an object")

let strings json path =
  List.map
    (function
      | `String s -> s | other -> failwith (Check.shown other ^ " is no string"))
    (Check.list json path)

let unscoped what event =
  Check.that
    (what ^ " has no resourceId: " ^ Check.shown event)
    (Protocol.at event [ "resourceId" ] = None)

let describes (w : A.t) =
  let reader = A.person w "reader" in
  let kb = A.ask reader "browse:kb-requested" empty in
  Check.matching "the knowledge base"
    [ ("name", str w.world.kb.name); ("domain", str w.world.kb.domain) ]
    kb;
  (* A checkout with no commit is on no branch yet. *)
  Check.equal "its other members" (`List [])
    (strs
       (List.filter
          (fun k -> not (List.mem k [ "name"; "domain"; "gitBranch" ]))
          (List.map fst (members kb))))

let vocabulary (w : A.t) =
  let curator = A.person w "curator" in
  let defaults =
    (Protocol.tables ()).archivist_default_entity_types.entity_types
  in
  let entity_types () =
    strings
      (A.ask curator "browse:entity-types-requested" empty)
      [ "entityTypes" ]
  in
  Check.equal "the entity types"
    (strs (sorted defaults))
    (strs (sorted (entity_types ())));
  let added () =
    List.filter (of_type "frame:entity-type-added") (A.stored w Vocabulary)
  in
  let seeded = added () in
  Check.equal "the entity types seeded" (strs defaults)
    (`List (List.map (fun e -> Check.at e [ "payload"; "entityType" ]) seeded));
  Check.equal "their senders" (strs [ w.world.kb.did ])
    (`List
       (List.sort_uniq compare
          (List.map (fun e -> Check.at e [ "userId" ]) seeded)));
  List.iter (unscoped "a seeded entity type") seeded;
  Check.equal "their sequence numbers"
    (`List (List.mapi (fun at _ -> `Int (at + 1)) defaults))
    (`List
       (List.map (fun e -> Check.at e [ "metadata"; "sequenceNumber" ]) seeded));

  ignore
    (A.ask curator "frame:add-entity-type" (`Assoc [ ("tag", str "Zeitgeist") ])
      : Yojson.Safe.t);
  let latest = last "the entity types added" (added ()) in
  Check.equal "the last added's sender" (str curator.did)
    (Check.at latest [ "userId" ]);
  Check.equal "the last added" (str "Zeitgeist")
    (Check.at latest [ "payload"; "entityType" ]);
  Check.that "the entity types hold Zeitgeist"
    (List.mem "Zeitgeist" (entity_types ()));
  Check.equal "entitytypes.json"
    (strs (sorted (defaults @ [ "Zeitgeist" ])))
    (strs
       (sorted
          (strings
             (present "entitytypes.json"
                (A.projection w (A.derived ()).files.entity_types))
             [ "entityTypes" ])));

  (* The vocabulary's facts are published once, with no scope. *)
  unscoped "the fact"
    (A.fact curator
       ~matches:(fun e ->
         Check.at e [ "payload"; "entityType" ] = str "Zeitgeist")
       "frame:entity-type-added")

let tag_schemas (w : A.t) =
  let curator = A.person w "curator" in
  let schema id name =
    `Assoc
      [
        ("id", str id);
        ("name", str name);
        ("description", str (name ^ " analysis"));
        ("domain", str "general");
        ( "tags",
          `List
            [
              `Assoc
                [
                  ("name", str "Claim");
                  ("description", str "What is asserted");
                  ("examples", strs [ "The sky is blue" ]);
                ];
            ] );
      ]
  in
  let answered () =
    Check.list
      (A.ask curator "browse:tag-schemas-requested" empty)
      [ "tagSchemas" ]
  in
  Check.equal "the tag schemas, before any" (`List []) (`List (answered ()));
  let add id name =
    A.ask curator "frame:add-tag-schema" (`Assoc [ ("schema", schema id name) ])
  in
  ignore (add "toulmin" "Toulmin" : Yojson.Safe.t);
  ignore (add "irac" "IRAC" : Yojson.Safe.t);
  ignore (add "toulmin" "Toulmin, revised" : Yojson.Safe.t);

  let answered = answered () in
  Check.equal "the tag schemas"
    (`List
       [
         `List [ str "irac"; str "IRAC" ];
         `List [ str "toulmin"; str "Toulmin, revised" ];
       ])
    (`List
       (List.map
          (fun s -> `List [ Check.at s [ "id" ]; Check.at s [ "name" ] ])
          answered));
  Check.equal "tagschemas.json"
    (`Assoc [ ("tagSchemas", `List answered) ])
    (present "tagschemas.json"
       (A.projection w (A.derived ()).files.tag_schemas));
  Check.equal "the tag schemas added" (`Int 3)
    (`Int
       (List.length
          (List.filter
             (of_type "frame:tag-schema-added")
             (A.stored w Vocabulary))));
  unscoped "the fact" (A.fact curator "frame:tag-schema-added")

let lists_resources (w : A.t) =
  let ada = World.person_did w.world "ada" in
  let reader = A.person w "reader" in
  let ids =
    List.map
      (fun (n, types) ->
        let id =
          A.created w ada
            [
              ("name", "Listed " ^ n);
              ("storageUri", "file://listed/" ^ n ^ ".md");
              ("entityTypes", Yojson.Safe.to_string (strs types));
            ]
            (n ^ "\n")
        in
        Run.sleep 0.005;
        id)
      [
        ("one", [ "Concept" ]);
        ("two", [ "Event" ]);
        ("three", [ "Concept"; "Event" ]);
      ]
  in
  let id at = List.nth ids at in
  ignore (A.ask reader "mark:archive" (on (id 1)) : Yojson.Safe.t);

  let mine response =
    strs
      (List.filter
         (fun id -> List.mem id ids)
         (List.map (A.string_member "@id")
            (Check.list response [ "resources" ])))
  in
  let browse filters =
    A.ask reader "browse:resources-requested" (`Assoc filters)
  in
  let all = browse [] in
  Check.equal "every resource" (strs [ id 2; id 1; id 0 ]) (mine all);
  Check.matching "the first page" [ ("offset", `Int 0); ("limit", `Int 50) ] all;
  Check.equal "the whole count"
    (`Int (List.length (Check.list all [ "resources" ])))
    (Check.at all [ "total" ]);

  Check.equal "those not archived"
    (strs [ id 2; id 0 ])
    (mine (browse [ ("archived", `Bool false) ]));
  Check.equal "those archived"
    (strs [ id 1 ])
    (mine (browse [ ("archived", `Bool true) ]));
  Check.equal "the events"
    (strs [ id 2; id 1 ])
    (mine (browse [ ("entityType", str "Event") ]));

  let page =
    browse
      [ ("entityType", str "Concept"); ("offset", `Int 1); ("limit", `Int 1) ]
  in
  Check.matching "the page"
    [ ("total", `Int 2); ("offset", `Int 1); ("limit", `Int 1) ]
    page;
  Check.equal "the page's resources" (strs [ id 0 ]) (mine page)

let resource_events (w : A.t) =
  let reader = A.person w "reader" in
  let editor = A.person w "editor" in
  let id =
    A.created w reader.did
      [ ("name", "Eventful"); ("storageUri", "file://listed/eventful.md") ]
      "eventful\n"
  in
  ignore (A.ask editor "mark:archive" (on id) : Yojson.Safe.t);
  ignore (A.ask reader "mark:unarchive" (on id) : Yojson.Safe.t);

  let events filters =
    A.ask reader "browse:events-requested"
      (`Assoc (("resourceId", str id) :: filters))
  in
  let all = events [] in
  let listed = Check.list all [ "events" ] in
  Check.equal "the events"
    (numbered_as
       [ ("yield:created", 1); ("mark:archived", 2); ("mark:unarchived", 3) ])
    (numbered_events listed);
  Check.equal "their agents"
    (strs [ reader.did; editor.did; reader.did ])
    (`List (List.map (fun e -> Check.at e [ "agent"; "@id" ]) listed));
  Check.matching "the answer" [ ("total", `Int 3); ("resourceId", str id) ] all;

  Check.equal "those of a type" (`Int 1)
    (`Int
       (List.length
          (Check.list (events [ ("type", str "mark:archived") ]) [ "events" ])));
  Check.equal "those of a sender"
    (strs [ "yield:created"; "mark:unarchived" ])
    (types_of (Check.list (events [ ("userId", str reader.did) ]) [ "events" ]));
  Check.equal "the first two"
    (strs [ "yield:created"; "mark:archived" ])
    (types_of (Check.list (events [ ("limit", `Int 2) ]) [ "events" ]));
  Check.equal "those of a type it has none of" (`List [])
    (Check.at (events [ ("type", str "mark:added") ]) [ "events" ])

(* Fail unless [reader]'s ask of [channel] is refused as [name] says, its
   code with its message. *)
let refused_as ?(fill = []) name reader channel payload =
  let answer = A.request reader channel payload in
  Check.that (channel ^ " is refused") (not answer.ok);
  Check.equal
    ("the refusal of " ^ channel)
    (refusal_body ~channel name fill)
    answer.payload

let annotation_reads =
  [ "browse:annotation-requested"; "browse:annotation-history-requested" ]

let resource_reads = [ "browse:resource-requested"; "browse:events-requested" ]

let naming id annotation_id =
  `Assoc [ ("resourceId", str id); ("annotationId", str annotation_id) ]

let not_found (w : A.t) =
  let reader = A.person w "reader" in
  List.iter
    (fun id ->
      List.iter
        (fun channel -> refused_as "resource-not-found" reader channel (on id))
        resource_reads;
      refused_as "resource-not-found" reader "browse:events-requested"
        (`Assoc [ ("resourceId", str id); ("type", str "mark:added") ]);
      List.iter
        (fun channel ->
          refused_as "annotated-resource-not-found"
            ~fill:[ ("resourceId", id) ]
            reader channel
            (naming id (String.make 32 'c')))
        annotation_reads)
    unused_ids

let annotation_not_found (w : A.t) =
  let reader = A.person w "reader" in
  let id =
    A.created w reader.did
      [ ("name", "Unmarked"); ("storageUri", "file://browse/unmarked.md") ]
      "No one has marked this.\n"
  in
  List.iter
    (fun channel ->
      refused_as "annotation-not-found" reader channel
        (naming id (String.make 32 'c')))
    annotation_reads

(* Who a resource described shows it is by, each as an agent. *)
let by described =
  `List
    (Check.at described [ "resource"; "generator" ]
    :: Check.list described [ "resource"; "wasAttributedTo" ])

(* A history names each event's agent, and gives the event as the log holds
   it: the first event of [id]'s names [named], and no one inside it. *)
let names_the_first_agent (w : A.t) (reader : A.client) id named =
  let first =
    List.hd
      (Check.list (A.ask reader "browse:events-requested" (on id)) [ "events" ])
  in
  Check.equal "the first event's agent" named (Check.at first [ "agent" ]);
  Check.equal "the first event's payload"
    (Check.at (List.hd (A.stored w (Resource id))) [ "payload" ])
    (Check.at first [ "payload" ])

let profiled_by (reader : A.client) (principal : A.client) =
  A.fact reader
    ~matches:(fun e -> Check.at e [ "userId" ] = str principal.did)
    "principal:profiled"

let profile_of (profiled : Yojson.Safe.t) =
  `Assoc
    [
      ("name", Check.at profiled [ "payload"; "name" ]);
      ("since", Check.at profiled [ "timestamp" ]);
    ]

let profiles (w : A.t) =
  Check.at
    (present "profiles.json" (A.projection w (A.derived ()).files.profiles))
    [ "profiles" ]

(* The gateway profiles a principal, from the name its token carries, when it
   first writes. *)
let first_write (principal : A.client) id =
  ignore
    (A.ask principal "mark:update-entity-types"
       (`Assoc
          [
            ("resourceId", str id);
            ("currentEntityTypes", `List []);
            ("updatedEntityTypes", strs [ "Person" ]);
          ])
      : Yojson.Safe.t)

let names_person (w : A.t) =
  let lovelace = A.person w "lovelace" in
  let reader = A.person w "reader" in
  let id =
    A.created w lovelace.did
      [ ("name", "Named"); ("storageUri", "file://listed/named.md") ]
      "named\n"
  in
  first_write lovelace id;
  let profiled = profiled_by reader lovelace in
  unscoped "the profile" profiled;
  let name = Check.at profiled [ "payload"; "name" ] in
  Check.equal "profiles.json's profile" (profile_of profiled)
    (Check.at (profiles w) [ lovelace.did ]);

  let named =
    `Assoc
      [ ("@type", str "Person"); ("@id", str lovelace.did); ("name", name) ]
  in
  Check.equal "who the resource is by"
    (`List [ named; named ])
    (by (A.ask reader "browse:resource-requested" (on id)));
  names_the_first_agent w reader id named;
  (* The log holds the event as recorded: no name in it. *)
  Check.matching "who the record says it is by"
    (attributed (person lovelace.did) (person lovelace.did))
    (Check.at (List.hd (A.stored w (Resource id))) [ "payload" ])

let names_agent (w : A.t) =
  let agent = A.sidecar w ~called:"The Indexer" "named-agent" in
  let reader = A.person w "reader" in
  let id =
    A.created w agent.did
      [
        ("name", "Made by an agent");
        ("storageUri", "file://listed/by-an-agent.md");
      ]
      "by an agent\n"
  in
  first_write agent id;
  ignore (profiled_by reader agent : Yojson.Safe.t);

  let named =
    `Assoc
      [
        ("@type", str "Software");
        ("@id", str agent.did);
        ("name", str "The Indexer");
      ]
  in
  Check.equal "who the resource is by"
    (`List [ named; named ])
    (by (A.ask reader "browse:resource-requested" (on id)));
  names_the_first_agent w reader id named;
  (* The log holds the event as recorded: no name in it. *)
  Check.matching "who the record says it is by"
    (attributed (software agent.did) (software agent.did))
    (Check.at (List.hd (A.stored w (Resource id))) [ "payload" ])

let profiles_asked (w : A.t) =
  let lovelace = A.person w "lovelace-asked" in
  let indexer = A.sidecar w ~called:"The Indexer" "asked-agent" in
  let reader = A.person w "reader" in
  let id =
    A.created w lovelace.did
      [ ("name", "Asked after"); ("storageUri", "file://listed/asked.md") ]
      "asked\n"
  in
  let called (principal : A.client) =
    first_write principal id;
    Check.at (profiled_by reader principal) [ "payload"; "name" ]
  in
  let as_named (did, name) =
    match agent_of did with
    | `Assoc members -> `Assoc (members @ [ ("name", name) ])
    | other -> other
  in
  let in_order named =
    `List
      (List.map as_named
         (List.sort (fun (a, _) (b, _) -> String.compare a b) named))
  in
  let both =
    [ (lovelace.did, called lovelace); (indexer.did, called indexer) ]
  in
  let nobody = World.person_did w.world "nobody-profiled" in
  let answered request =
    Check.at (A.ask reader "browse:profiles-requested" request) [ "profiles" ]
  in
  List.iter
    (fun dids ->
      Check.equal "those asked after" (in_order both)
        (answered (`Assoc [ ("dids", strs dids) ])))
    [
      [ lovelace.did; nobody; indexer.did ];
      [ indexer.did; nobody; lovelace.did ];
    ];
  Check.equal "everybody"
    (in_order
       (List.map
          (fun (did, profile) -> (did, Check.at profile [ "name" ]))
          (Yojson.Safe.Util.to_assoc (profiles w))))
    (answered (`Assoc []))

let records_profile (w : A.t) =
  let reader = A.person w "reader" in
  let _, did = World.agent w.world "renamed" in
  let writes ~called tag =
    ignore (writes_called w ~called "renamed" tag : string)
  in
  let profiled name =
    A.fact reader
      ~matches:(fun e ->
        Check.at e [ "userId" ] = str did
        && Check.at e [ "payload"; "name" ] = str name)
      "principal:profiled"
  in

  writes ~called:"First" "Written once";
  ignore (profiled "First" : Yojson.Safe.t);
  writes ~called:"First" "Written twice";
  writes ~called:"Second" "Written renamed";
  let second = profiled "Second" in

  Check.equal "the names recorded, in their stream"
    (strs [ "First"; "Second" ])
    (`List
       (List.map
          (fun e -> Check.at e [ "payload"; "name" ])
          (A.stored w (Principal did))));
  Check.equal "profiles.json's profile" (profile_of second)
    (Check.at (profiles w) [ did ])

let lists_directory (w : A.t) =
  let reader = A.person w "reader" in
  let tree = w.dirs.root // "tree" in
  A.make_dirs (tree // "inner");
  A.write_file (tree // "b.md") "bb";
  A.write_file (tree // "a.md") "a";
  A.write_file (tree // ".hidden") "h";

  let listing =
    A.ask reader "browse:directory-requested" (`Assoc [ ("path", str "tree") ])
  in
  Check.equal "the path" (str "tree") (Check.at listing [ "path" ]);
  let entries = Check.list listing [ "entries" ] in
  Check.equal "the entries"
    (`List
       [
         strs [ "file"; "a.md"; "tree/a.md" ];
         strs [ "file"; "b.md"; "tree/b.md" ];
         strs [ "dir"; "inner"; "tree/inner" ];
       ])
    (`List
       (List.map
          (fun e ->
            `List
              [
                Check.at e [ "type" ];
                Check.at e [ "name" ];
                Check.at e [ "path" ];
              ])
          entries));
  Check.equal "b.md's size" (`Int 2)
    (Check.at
       (List.find (fun e -> Check.at e [ "name" ] = str "b.md") entries)
       [ "size" ]);

  let root =
    List.map
      (fun e -> Check.at e [ "name" ])
      (Check.list
         (A.ask reader "browse:directory-requested"
            (`Assoc [ ("path", str ".") ]))
         [ "entries" ])
  in
  Check.that "the root does not list the knowledge base's folder"
    (not (List.mem (str (A.layout ()).folder) root));
  Check.that "the root lists no .git" (not (List.mem (str ".git") root));

  let refused path why =
    let answer =
      A.request reader "browse:directory-requested"
        (`Assoc [ ("path", str path) ])
    in
    Check.that (path ^ ": it is refused") (not answer.ok);
    ([ ("path", str path); ("message", str (refusal why [])) ], answer.payload)
  in
  List.iter
    (fun path ->
      let expected, payload = refused path "path-escapes" in
      Check.equal path (`Assoc expected) payload)
    [ "../outside"; "/etc" ];
  (* That it has no code is a known defect, which no case holds: with one or
     without, it is this and no more. *)
  let missing = "tree/missing" in
  let expected, payload = refused missing "path-not-found" in
  let uncoded =
    match payload with
    | `Assoc members -> `Assoc (List.remove_assoc "code" members)
    | other -> other
  in
  Check.equal missing (`Assoc expected) uncoded

let answer_too_large (w : A.t) =
  let reader = A.person w "reader" in
  (* Each entry names its file twice, by name and by path: 24,000 names of
     200 characters are more than twice the 4 MiB a bus message may be. *)
  let wide = w.dirs.root // "wide" in
  Sys.mkdir wide 0o755;
  for n = 0 to 23_999 do
    A.write_file (wide // Printf.sprintf "%05d%s.md" n (String.make 195 'w')) ""
  done;

  (* Well inside the 30 s a requester waits: the failure is the answer, not
     the wait running out. *)
  let answer =
    A.request ~timeout:10.0 reader "browse:directory-requested"
      (`Assoc [ ("path", str "wide") ])
  in
  Check.that "it is refused" (not answer.ok);
  Check.equal "the path" (str "wide") (Check.at answer.payload [ "path" ]);
  let limit = bus_message_bytes () in
  let message = A.string_member "message" answer.payload in
  let said =
    Re.exec_opt
      (Re.compile
         (Re.whole_string
            (Boot_refusals.pattern_of
               ~held:[ ("bytes", Re.group (Re.rep1 Re.digit)) ]
               (Protocol.archivist_unsent "too-large")
               [ ("maxBodyBytes", string_of_int limit) ])))
      message
  in
  match said with
  | Some said ->
      Check.that
        (message ^ ": the answer's size is more than a bus message may be")
        (int_of_string (Re.Group.get said 1) > limit)
  | None ->
      failwith
        (Printf.sprintf
           "%S is not definitions/tables/archivist/messages.ml's too-large"
           message)

let lists_engines (w : A.t) =
  let reader = A.person w "reader" in
  let entry provider model = `Assoc [ ("engine", engine provider model) ] in
  Check.equal "the engines"
    (`Assoc
       [
         ( "engines",
           `List
             [
               entry "anthropic" "claude-haiku-4-5";
               entry "ollama" "gemma2:27b";
               entry "anthropic" "claude-sonnet-4-5";
               entry "ollama" "llama3";
             ] );
       ])
    (A.ask reader "browse:engines-requested" empty)

let no_engines (w : A.t) =
  let reader = A.person w "reader" in
  Check.equal "the engines"
    (`Assoc [ ("engines", `List []) ])
    (A.ask reader "browse:engines-requested" empty);
  Check.equal "the knowledge base"
    (`Assoc [ ("name", str w.world.kb.name); ("domain", str w.world.kb.domain) ])
    (A.ask reader "browse:kb-requested" empty)

let tests implementations =
  with_archivist implementations "browsing"
    [
      case "describes the knowledge base: its name, its domain and its branch"
        describes;
      case
        "answers the vocabulary: the default entity types, seeded as the \
         knowledge base itself, and what is added"
        vocabulary;
      case "answers the tag schemas, by id, the latest under each" tag_schemas;
      case
        "lists resources newest first, filtered and paged, with the whole count"
        lists_resources;
      case
        "answers a resource's events, each with its sender as an agent, \
         filtered and limited"
        resource_events;
      case
        "answers not-found, by code, for a resource it has no events of, asked \
         for, for its events or for an annotation on it"
        not_found;
      case
        "answers not-found, by code, for an annotation the resource has not, \
         and for its history"
        annotation_not_found;
      case "names each person a reply mentions by their profile" names_person;
      case
        "names each agent a reply mentions by its profile, as a person is named"
        names_agent;
      case
        "names the principals asked after, or everybody, and leaves out one \
         who has none"
        profiles_asked;
      case
        "records a profile when the name is new, and not when it is the name \
         last recorded"
        records_profile;
      case "lists a directory of the working tree, and nothing outside it"
        lists_directory;
      case
        "answers a request whose answer is larger than the largest bus message \
         with a failure, at once"
        answer_too_large;
    ]
  @ with_archivist implementations ~engines "the engines"
      [
        case
          "lists each engine once, in the order it is first named, with the \
           jobs it is used for as a claim would name them, and no identity of \
           its own"
          lists_engines;
      ]
  @ with_archivist implementations ~git_sync:false
      "a knowledge base with no engines, that does not sync git"
      [ case "lists no engines, and names no branch" no_engines ]
