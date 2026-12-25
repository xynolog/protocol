(* What the archivist files share: a file's cases run against an Archivist
   world of their own, and the parts of what a case sends and reads. *)

open Xynolog_conformance
module A = Archivist_world

(* The end of a case on [w]: the streams it opened and the responses it read
   held to carrying nothing the spec does not allow. *)
let ended w body =
  World.end_case
    ~account:(fun () -> "Archivist output:\n" ^ String.concat "\n" (A.output w))
    ~settle:(fun () -> A.drain w)
    body

(* [cases] against one Archivist world, under [title]. The world's options
   are [A.create]'s. *)
let with_archivist (implementations : Implementations.t) ?git_sync ?engines
    ?staging ?before ?env ?git_tripwire title cases =
  let made =
    Suite.world ("archivist/" ^ title)
      ~make:(fun () ->
        A.create ?git_sync ?engines ?staging ?before ?env ?git_tripwire
          ~gateway:implementations.gateway ~command:implementations.archivist ())
      ~close:A.close
  in
  List.map
    (fun (c : A.t Case.t) ->
      Case.test ~category:[ title ] c (fun () ->
          let w = made () in
          ended w (fun () -> c.run w)))
    cases

(* An Archivist world of a case's own, made with [A.create]'s options and
   closed when [run] ends. *)
let own_world (implementations : Implementations.t) ?git_sync ?engines ?staging
    ?before ?env ?git_tripwire run =
  let w =
    A.create ?git_sync ?engines ?staging ?before ?env ?git_tripwire
      ~gateway:implementations.gateway ~command:implementations.archivist ()
  in
  Fun.protect ~finally:(fun () -> A.close w) @@ fun () ->
  ended w (fun () -> run w)

let str s = `String s
let strs items = `List (List.map str items)
let ints numbers = `List (List.map (fun n -> `Int n) numbers)
let sorted items = List.sort compare items
let ( // ) = Filename.concat

(* The span kinds the cases name, as OTLP numbers them. *)
let producer = Protocol.otlp_kind Producer
let consumer = Protocol.otlp_kind Consumer

let present what = function
  | Some value -> value
  | None -> failwith (what ^ " is absent")

let last what items =
  match List.rev items with
  | item :: _ -> item
  | [] -> failwith (what ^ " holds nothing")

(* A reply's body, which must be JSON. *)
let json_of what (reply : Call.reply) =
  match reply.json with
  | Some json -> json
  | None -> failwith (what ^ " is not JSON: " ^ Call.shown reply.text)

(* A reply's header [name], or null where it has none. *)
let header (reply : Call.reply) name =
  match Http.Header.get reply.headers name with
  | Some value -> str value
  | None -> `Null

(* A resource's view, which the Archivist must keep. *)
let view w id = present ("the view of " ^ id) (A.view w id)

(* The fields of an upload named [name], at [storage_uri]. *)
let fields name storage_uri = [ ("name", name); ("storageUri", storage_uri) ]

(* The ResourceOrigin of content that came from [address], [learned] so. *)
let origin address learned =
  `Assoc [ ("address", str address); ("learned", str learned) ]

(* A PDF the reader uploads. *)
let scan (w : A.t) name storage_uri content =
  A.created w
    (World.person_did w.world "reader")
    [
      ("name", name); ("storageUri", storage_uri); ("format", "application/pdf");
    ]
    content

(* What a command of the vocabulary's is answered with: whether it changed
   anything. *)
let changed whether = `Assoc [ ("changed", `Bool whether) ]

(* A command's payload naming the resource [id] alone. *)
let on id = `Assoc [ ("resourceId", str id) ]

(* Ids no resource has, `__system__` like any other. *)
let unused_ids = [ "0123456789abcdef0123456789abcdef"; "__system__" ]

(* The bytes at [uri], as `yield:update` states them of a resource. *)
let new_content id uri bytes =
  `Assoc
    [
      ("resourceId", str id);
      ("storageUri", str uri);
      ("contentChecksum", str (A.sha256 bytes));
      ("byteSize", `Int (String.length bytes));
    ]

(* Put [bytes] at [uri], and tell the Archivist, with the place [spelled] so,
   that they are the resource's new content. *)
let renewed ?(spelled = Fun.id) w editor id uri bytes =
  A.write w uri bytes;
  ignore
    (A.ask editor "yield:update" (new_content id (spelled uri) bytes)
      : Yojson.Safe.t)

(* The storage-uri index's entry for [uri], at which the resource [id] is. *)
let uri_entry uri id = `Assoc [ ("uri", str uri); ("resourceId", str id) ]
let of_type type_ event = Check.at event [ "type" ] = str type_
let types_of events = `List (List.map (fun e -> Check.at e [ "type" ]) events)

let sequence_of event =
  match Check.at event [ "metadata"; "sequenceNumber" ] with
  | `Int n -> n
  | other -> failwith (Check.shown other ^ " is no sequence number")

(* Wait for the first event of [stream] that [matches] accepts. *)
let recorded w stream what matches =
  ignore
    (Run.eventually what 10.0 (fun () ->
         List.find_opt matches (A.stored w stream))
      : Yojson.Safe.t)

(* Events, each by its type and its sequence number. *)
let numbered_events events =
  `List
    (List.map
       (fun e ->
         `List
           [
             Check.at e [ "type" ]; Check.at e [ "metadata"; "sequenceNumber" ];
           ])
       events)

let numbered_as pairs =
  `List (List.map (fun (type_, n) -> `List [ str type_; `Int n ]) pairs)

let from_sequence n = Printf.sprintf "?fromSequence=%d" n

(* One answer of a stream's events from the sequence number [first] on: its
   events, and the sequence number of the stream's last. *)
let stream_page w stream first =
  let reply = A.read_stream w stream (from_sequence first) in
  Check.equal (Call.shown reply.text) (`Int 200) (`Int reply.status);
  let answer = Option.get reply.json in
  ( Check.list answer [ "events" ],
    match Check.at answer [ "lastSequence" ] with
    | `Int n -> n
    | other -> failwith (Check.shown other ^ " is no lastSequence") )

(* The first fact on [c]'s stream of [channel], scoped to [id]: the
   message, and its frame. *)
let scoped_fact (c : A.client) what channel id =
  let message =
    Bus_stream.next c.stream what (fun m ->
        match m.frame with
        | Some f -> f.channel = channel && f.scope = Some id
        | None -> false)
  in
  match message.frame with
  | Some frame -> (message, frame)
  | None -> failwith (what ^ " carried no frame")

(* The id the gateway gives a scoped fact: its place in its stream. *)
let persisted_id frame =
  match Bus_stream.expected_id frame with
  | Persisted id -> id
  | Reply _ | Ephemeral -> failwith "a scoped fact's id is no persisted id"

(* An agent as the record holds one: who it is by its DID, what it is, and
   nothing else. *)
let agent type_ did = `Assoc [ ("@type", str type_); ("@id", str did) ]
let person = agent "Person"
let software = agent "Software"

(* Start the Archivist again with nothing but the log to build its views from. *)
let from_the_log (w : A.t) =
  ignore (Archivist.stop w.archivist : int option);
  Array.iter
    (fun entry -> Gateway.remove (w.dirs.state_home // entry))
    (Sys.readdir w.dirs.state_home);
  A.restart w

(* The agent the principal [did] is recorded as. *)
let agent_of did =
  let agents = Re.compile (Re.str ":agents:") in
  if Re.execp agents did then software did else person did

(* [representation] without what the Archivist says of its adding. *)
let as_added = function
  | `Assoc members ->
      `Assoc
        (List.filter
           (fun (name, _) -> not (List.mem name [ "created"; "generator" ]))
           members)
  | other -> failwith (Check.shown other ^ " is no representation")

(* The representations the resource [id] holds, each as it was added. Each but
   the display says when it was added and by whom, as an event that added its
   bytes has it. *)
let representations w id =
  let added =
    List.filter
      (of_type "yield:representation-added")
      (A.stored w (Resource id))
  in
  let checksum_of representation = Protocol.at representation [ "checksum" ] in
  `List
    (List.map
       (fun held ->
         let adding event =
           checksum_of (Check.at event [ "payload"; "representation" ])
           = checksum_of held
         in
         let says event =
           Protocol.at held [ "created" ] = Protocol.at event [ "timestamp" ]
           && Option.map Check.canonical (Protocol.at held [ "generator" ])
              = Some
                  (Check.canonical (agent_of (A.string_member "userId" event)))
         in
         if Protocol.at held [ "rel" ] <> Some (str "display") then
           Check.that
             (Printf.sprintf "%s says when it was added, and by whom"
                (Check.shown held))
             (List.exists (fun event -> adding event && says event) added);
         as_added held)
       (Check.list (Check.at (view w id) [ "resource" ]) [ "representations" ]))

(* Who the record says is behind a thing that [requester] asked for and
   [executor] made, each an agent. *)
let attributed requester executor =
  [
    ("creator", requester);
    ("generator", executor);
    ( "wasAttributedTo",
      `List
        (if requester = executor then [ executor ] else [ requester; executor ])
    );
  ]

(* What a sender says they did a thing with: one thing, called [name] and set
   by [settings]. *)
let made_with ?(settings = []) name =
  `List
    [
      `Assoc
        (("name", str name)
        :: (if settings = [] then [] else [ ("settings", `Assoc settings) ]));
    ]

(* A command's [payload], whose sender says they send it with [instrument]. *)
let said_with instrument = function
  | `Assoc members -> `Assoc (members @ [ ("instrument", instrument) ])
  | other -> failwith (Check.shown other ^ " is no command's payload")

(* The field of an upload's form that says it was made with [instrument]. *)
let form_with instrument = ("instrument", Yojson.Safe.to_string instrument)

(* A text annotation's parts, as mark:create-request takes them. *)
let highlight resource_id exact start =
  `Assoc
    [
      ("motivation", str "highlighting");
      ( "target",
        `Assoc
          [
            ("source", str resource_id);
            ( "selector",
              `List
                [
                  `Assoc
                    [
                      ("type", str "TextPositionSelector");
                      ("start", `Int start);
                      ("end", `Int (start + List.length (A.utf16_units exact)));
                    ];
                  `Assoc
                    [ ("type", str "TextQuoteSelector"); ("exact", str exact) ];
                ] );
          ] );
    ]

(* How many code points [text] holds. *)
let code_points text =
  let rec count at n =
    if at >= String.length text then n
    else
      count
        (at + Uchar.utf_decode_length (String.get_utf_8_uchar text at))
        (n + 1)
  in
  count 0 0

(* An anchored-text entry's body for [text], one word per line of the page.
   A word's offsets count code points. *)
let anchored_entry text =
  let words = String.split_on_char ' ' text in
  let _, lines =
    List.fold_left
      (fun (offset, lines) (index, word) ->
        let points = code_points word in
        ( offset + points + 1,
          `Assoc
            [
              ("p", `Int 1);
              ("y", `Int (700 - (index * 14)));
              ("h", `Int 12);
              ( "words",
                `List
                  [
                    `List
                      [
                        `Int 72;
                        `Int (points * 6);
                        `Int offset;
                        `Int (offset + points);
                      ];
                  ] );
            ]
          :: lines ))
      (0, [])
      (List.mapi (fun i w -> (i, w)) words)
  in
  `Assoc
    [
      ("text", str text);
      ("lines", `List (List.rev lines));
      ("method", str "ocr");
    ]

(* The agent [name] adds the entity type [tag], with a token by which its issuer
   calls it [called]: the gateway then publishes that as what it is called. Its
   DID. *)
let writes_called w ~called name tag =
  let agent = A.sidecar w ~called name in
  ignore
    (A.ask agent "frame:add-entity-type" (`Assoc [ ("tag", str tag) ])
      : Yojson.Safe.t);
  agent.did

(* [template], each [{hole}] filled from [fill]. *)
let filled template fill = Protocol.fill_template template fill
let messages () = (Protocol.tables ()).archivist_messages

module M = Xynolog_protocol.Tables.Archivist_messages

let refusal_item name =
  match
    List.find_opt
      (fun (r : M.refusals_item) -> r.name = name)
      (messages ()).refusals
  with
  | Some r -> r
  | None ->
      failwith
        ("definitions/tables/archivist/messages.ml states no refusal " ^ name)

(* The refusal [name] of definitions/tables/archivist/messages.ml, filled:
   [channel] is the operation refused. *)
let refusal ?(channel = "") name fill =
  filled (refusal_item name).message (("channel", channel) :: fill)

(* Places no caller may name (ARCHIVIST.md § The working tree), each with the
   refusal of it, which is the first there that applies. The cases' own places
   come first, so that an Archivist that takes one is found out before it is
   sent the knowledge base's. *)
let unnameable () =
  List.map
    (fun (name, uri) -> (uri, refusal name [ ("uri", uri) ]))
    [
      ("storage-uri-hidden", "file://docs/.hidden/page.md");
      ("storage-uri-hidden", "file://docs/.page.md");
      ("storage-uri-hidden", "file://docs/\u{feff}.hidden/page.md");
      ("storage-uri-scheme", "docs/.hidden/page.md");
      ("storage-uri-scheme", "../outside.md");
      ("storage-uri-outside", "file://");
      ("storage-uri-outside", "file://../outside.md");
      ("storage-uri-outside", "file://.xynolog/../inside.md");
      ("storage-uri-hidden", "file://.xynolog/config.yaml");
      ("storage-uri-hidden", "file://.git/config");
    ]

(* Whether each place no caller may name has a directory, the file that is
   there, and the last sequence number of each resource's stream. A URI with no
   `file://` is looked at as a path from the root. *)
let places_and_record w =
  let at (uri, _) =
    let path =
      if String.starts_with ~prefix:"file://" uri then A.content_path w uri
      else w.A.dirs.root // uri
    in
    let file = Sys.file_exists path && not (Sys.is_directory path) in
    ( uri,
      `List
        [
          `Bool (Sys.file_exists (Filename.dirname path));
          (if file then str (A.read_file path) else `Null);
        ] )
  in
  `Assoc
    (List.map at (unnameable ())
    @ List.map
        (fun (id, last) -> (id, `Int last))
        (sorted
           (List.filter_map
              (function A.Resource id, last -> Some (id, last) | _ -> None)
              (A.streams w))))

(* [refuses] is given each place no caller may name, and the refusal of it.
   What is at those places, and every resource's stream, are then as they
   were. *)
let holds_unnameable w refuses =
  let before = places_and_record w in
  List.iter (fun (uri, refusal) -> refuses uri refusal) (unnameable ());
  Check.equal "the places and the record" before (places_and_record w)

(* The payload of the failure the refusal [name] is answered with: its
   message, filled, and its code where it carries one. *)
let refusal_body ?channel name fill =
  `Assoc
    (("message", str (refusal ?channel name fill))
    ::
    (match (refusal_item name).code with
    | Some c -> [ ("code", str (M.command_error_code_value c)) ]
    | None -> []))

(* The message [name] of definitions/tables/archivist/messages.ml's [unsent],
   unfilled. *)
let unsent name =
  match
    List.find_opt
      (fun (u : M.unsent_item) -> u.name = name)
      (messages ()).unsent
  with
  | Some u -> u.message
  | None ->
      failwith
        ("definitions/tables/archivist/messages.ml states no unsent " ^ name)

(* The status a route answers the error [name] with. *)
let http_status name = (Protocol.archivist_error name).status

(* Fail unless [reply] is the error [name] a route answers with, filled: its
   status, and its body. *)
let holds_http_error what name fill (reply : Call.reply) =
  Check.equal (what ^ ": its status")
    (`Int (http_status name))
    (`Int reply.status);
  Check.equal (what ^ ": its body")
    (Protocol.archivist_error_body name fill)
    (json_of what reply)

(* The message [name] definitions/tables/archivist/messages.ml says the
   Archivist logs. *)
let logged name =
  match
    List.find_opt
      (fun (r : M.logged_item) -> r.name = name)
      (messages ()).logged
  with
  | Some r -> r
  | None ->
      failwith
        ("definitions/tables/archivist/messages.ml states no logged message "
       ^ name)

(* Fail unless [output] holds the Archivist's own boot refusal [name] in
   the line definitions/tables/service_environment/boot_refusals.ml states,
   each hole [fill] gives filled and any other some text on its line. *)
let holds_boot_refusal name fill output =
  let template =
    match
      List.find_opt (fun (r : M.boot_item) -> r.name = name) (messages ()).boot
    with
    | Some r -> r.refusal
    | None ->
        failwith
          ("definitions/tables/archivist/messages.ml states no boot refusal "
         ^ name)
  in
  let pattern =
    Boot_refusals.pattern_of
      ~held:[ ("refusal", Boot_refusals.pattern_of template fill) ]
      (Boot_refusals.table ()).line []
  in
  if not (Re.execp (Re.compile pattern) output) then
    failwith
      (Printf.sprintf
         "its output holds no line %s of the refusal %S, given %s:\n%s"
         (Boot_refusals.table ()).line template
         (String.concat ", "
            (List.map (fun (k, v) -> Printf.sprintf "%s=%S" k v) fill))
         output)

(* The first [n] entity types of the vocabulary an Archivist seeds at boot
   (definitions/tables/archivist/default_entity_types.ml), in its order. *)
let entity_types n =
  let seeded =
    (Protocol.tables ()).archivist_default_entity_types.entity_types
  in
  if List.length seeded < n then
    failwith
      (Printf.sprintf
         "definitions/tables/archivist/default_entity_types.ml seeds %d entity \
          types, and a case needs %d"
         (List.length seeded) n);
  List.filteri (fun at _ -> at < n) seeded

let lacks what json path =
  Check.that
    (Printf.sprintf "%s: %s holds %s" what (Check.shown json)
       (String.concat "." path))
    (Protocol.at json path = None)

(* Fail unless [thing] says it was made with [instrument], or with nothing. *)
let says what instrument thing =
  match instrument with
  | Some instrument -> Check.matching what [ ("instrument", instrument) ] thing
  | None -> lacks what thing [ "instrument" ]

(* What the resource [id], and each of its representations, says it was made
   with. *)
let made_with_each w id what resource representations =
  let held = Check.at (view w id) [ "resource" ] in
  says (what ^ ": the resource") resource held;
  let shown = Check.list held [ "representations" ] in
  Check.equal
    (what ^ ": its representations")
    (`Int (List.length representations))
    (`Int (List.length shown));
  List.iteri
    (fun at (instrument, representation) ->
      says
        (Printf.sprintf "%s: its representation %d" what at)
        instrument representation)
    (List.combine representations shown)

(* The one value definitions/schemas/components/schemas/annotation.ml allows
   its [member]. *)
let annotation_constant member =
  match
    Option.bind (Protocol.json_of "components/schemas/Annotation.json")
      (fun schema -> Protocol.at schema [ "properties"; member; "enum" ])
  with
  | Some (`List [ value ]) -> value
  | _ ->
      failwith
        ("definitions/schemas/components/schemas/annotation.ml allows its "
       ^ member ^ " no one value")

(* Where [exact] starts in [text], in UTF-16 code units. *)
let offset_in text exact =
  match Re.exec_opt (Re.compile (Re.str exact)) text with
  | Some found ->
      List.length (A.utf16_units (String.sub text 0 (Re.Group.start found 0)))
  | None -> failwith (Printf.sprintf "%S holds no %S" text exact)

(* An annotation as a worker or an importer sends one whole, on [exact] in
   [text], with [extra]'s members over its own. *)
let whole ?(extra = []) text resource_id exact =
  let start = offset_in text exact in
  let own =
    [
      ("@context", annotation_constant "@context");
      ("type", annotation_constant "type");
      ("id", str (String.concat "" (String.split_on_char '-' (Fresh.uuid ()))));
      ("motivation", str "highlighting");
      ( "target",
        `Assoc
          [
            ("source", str resource_id);
            ( "selector",
              `List
                [
                  `Assoc
                    [
                      ("type", str "TextPositionSelector");
                      ("start", `Int start);
                      ("end", `Int (start + List.length (A.utf16_units exact)));
                    ];
                  `Assoc
                    [ ("type", str "TextQuoteSelector"); ("exact", str exact) ];
                ] );
          ] );
      ("created", str "2026-01-01T00:00:00.000Z");
      ("modified", str "2026-01-01T00:00:00.000Z");
    ]
  in
  `Assoc
    (List.filter (fun (key, _) -> not (List.mem_assoc key extra)) own @ extra)

let id_of annotation = A.string_member "id" annotation
let ids annotations = `List (List.map (fun a -> str (id_of a)) annotations)

(* A mark:commit of [annotations] on [id], citing [job_id] when given. *)
let commit ?job_id id annotations =
  `Assoc
    ([ ("resourceId", str id) ]
    @ (match job_id with Some j -> [ ("jobId", str j) ] | None -> [])
    @ [ ("annotations", `List annotations) ])

(* The id of the annotation [c] asks to be made on [id] by [request]. *)
let marked (c : A.client) id request =
  A.string_member "annotationId"
    (A.ask c "mark:create-request"
       (`Assoc [ ("resourceId", str id); ("request", request) ]))
