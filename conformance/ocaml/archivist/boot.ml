(* Boot, health and shutdown (ARCHIVIST.md § Configuration, § Boot and
   shutdown): the one document the Archivist reads, every way it refuses to
   start, in the words definitions/tables/service_environment/boot_refusals.ml
   and definitions/tables/archivist/messages.ml state, a gateway of another
   knowledge base among them, what its health answers, and a clean stop. *)

open Xynolog_conformance
open Support
open Case

let schema = "ArchivistConfig"

let holds ?fault name fill output =
  Boot_refusals.holds ~line:true ?fault ~service:Archivist ~schema name fill
    output

(* A launch like the world's, on a port of its own: its document changed by
   [change], its environment [env] when given. *)
let launch ?(change = Fun.id) ?env ?args (w : A.t) =
  Archivist.launched ?args ~command:w.archivist.launch.command
    ~document:
      (change (Edit.set_at [ "port" ] (`Int (Net.free_port ())) (A.settings w)))
    (Option.value env ~default:(A.env w))

(* What an Archivist that must refuse wrote, once it has exited with the
   table's exit code. *)
let refused what l =
  let code, output = Archivist.refused_boot l in
  let output = String.concat "\n" output in
  Check.equal
    (Printf.sprintf "%s: its exit code\n%s" what output)
    (`Int (Boot_refusals.exit_code ()))
    (match code with Some c -> `Int c | None -> `Null);
  output

(* A knowledge base of its own beside the world's, for a boot that must be
   refused: its project file [config] when given, a checkout when [git]. *)
let tree ?config ~git run =
  let base = Filename.temp_dir "conformance-kb-refused-" "" in
  let root = Filename.concat base "kb" in
  Sys.mkdir root 0o755;
  Sys.mkdir (Filename.concat root (A.layout ()).folder) 0o755;
  Option.iter
    (A.write_file (Filename.concat root (A.layout ()).files.project_file.path))
    config;
  if git then
    Result.iter_error
      (fun err -> failwith ("git init failed: " ^ err))
      (A.git_in root [ "init"; "--quiet" ]);
  Fun.protect ~finally:(fun () -> Gateway.remove base) (fun () -> run root)

let in_tree root = Edit.set_at [ "root" ] (str root)

let health w =
  let health = A.http w ~anonymous:true ~route:"/health" "GET" "/health" in
  Check.equal "its health's status" (`Int 200) (`Int health.status);
  Check.that "its health is JSON"
    (match Http.Header.get health.headers "content-type" with
    | Some t -> String.starts_with ~prefix:"application/json" t
    | None -> false);
  let json = Option.get health.json in
  Check.equal "its health's refusals as an ArchivistHealth" (`List [])
    (`List
       (List.map
          (fun r -> `String r)
          (Protocol.refusals (Protocol.service_schema "ArchivistHealth") json)));
  (* The schema holds each actor once; the order is its enum's. *)
  let actors =
    match
      Option.bind (Protocol.json_of "archivist/ArchivistHealth.json")
        (fun schema ->
          Protocol.at schema [ "properties"; "actors"; "items"; "enum" ])
    with
    | Some actors -> actors
    | None -> failwith "ArchivistHealth states no actors"
  in
  Check.equal "its health"
    (`Assoc [ ("status", str "ok"); ("actors", actors) ])
    json

let nowhere w =
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      (fields "Held" "file://docs/held.md")
      "held\n"
  in
  List.iter
    (fun path ->
      let reply = A.http w "GET" path in
      Check.equal (path ^ ": its status") (`Int 404) (`Int reply.status);
      Check.equal (path ^ ": its body") (str "") (str reply.text))
    [ "/api/health"; "/"; "/resources/abc"; A.resource_path id "/jsonld" ]

let configured w =
  Check.equal "the world's document's refusals as an ArchivistConfig" (`List [])
    (`List
       (List.map
          (fun r -> `String r)
          (Protocol.refusals (Protocol.service_schema schema) (A.settings w))));
  ignore (Protocol.operation Archivist "GET" "/health")

let temporary name = Filename.concat (Filename.get_temp_dir_name ()) name

(* How it is started wrong, and the refusal it must write. *)
let unstarted =
  [
    ( "started without --config",
      fun w -> (launch ~args:(fun _ -> []) w, "unnamed", []) );
    ( "with --config naming no file",
      fun w ->
        let path =
          temporary (Printf.sprintf "absent-%s.json" (Fresh.uuid ()))
        in
        ( launch ~args:(fun _ -> [ "--config"; path ]) w,
          "unreadable",
          [ ("path", path) ] ) );
    ( "with a document that is not JSON",
      fun w ->
        let path =
          temporary
            (Printf.sprintf "archivist-not-json-%s.json" (Fresh.uuid ()))
        in
        Out_channel.with_open_bin path (fun out ->
            output_string out "gatewayUrl = \"http://gateway\"\n");
        ( launch ~args:(fun _ -> [ "--config"; path ]) w,
          "not-json",
          [ ("path", path) ] ) );
  ]

let actors_engine engine =
  Edit.set_at [ "engines"; "actors" ] (`Assoc [ ("matcher", `Assoc engine) ])

(* A document broken as a case means it, and the fault its refusal says. *)
let broken =
  [
    ( "missing the gateway",
      Edit.remove_at [ "gatewayUrl" ],
      Boot_refusals.lacks "gatewayUrl" );
    ( "missing the issuer",
      Edit.remove_at [ "identity" ],
      Boot_refusals.lacks "identity" );
    ( "missing the working tree",
      Edit.remove_at [ "root" ],
      Boot_refusals.lacks "root" );
    ( "missing the state volume",
      Edit.remove_at [ "stateHome" ],
      Boot_refusals.lacks "stateHome" );
    ( "missing a staging bound",
      Edit.remove_at [ "staging"; "maxWaitMs" ],
      Boot_refusals.lacks "staging.maxWaitMs" );
    ( "not saying whether to rebuild",
      Edit.remove_at [ "skipRebuild" ],
      Boot_refusals.lacks "skipRebuild" );
    ( "with an engine of a provider it does not know",
      actors_engine [ ("provider", str "mistral"); ("model", str "m") ],
      Boot_refusals.malformed "engines.actors.matcher.provider" );
    ( "with an engine carrying a credential",
      actors_engine
        [
          ("provider", str "ollama");
          ("model", str "m");
          ("apiKey", str "hunter2");
        ],
      Boot_refusals.malformed "engines.actors.matcher.apiKey" );
    ( "with a field the schema does not have",
      (function
      | `Assoc members -> `Assoc (members @ [ ("stateDir", str "/state") ])
      | other -> other),
      Boot_refusals.malformed "stateDir" );
  ]

let without_account w =
  let output =
    refused "no service account"
      (launch
         ~env:
           (List.filter
              (fun (name, _) -> name <> "XYNOLOG_OIDC_CLIENT_SECRET")
              (A.env w))
         w)
  in
  holds "no-service-account"
    [ ("missing", "XYNOLOG_OIDC_CLIENT_SECRET") ]
    output

let no_project_file (w : A.t) =
  tree ~git:false (fun root ->
      holds_boot_refusal "no-project-file" []
        (refused "no project file" (launch ~change:(in_tree root) w)))

let not_a_checkout (w : A.t) =
  tree ~config:(A.project_file w.world.kb ~git_sync:true) ~git:false
    (fun root ->
      holds_boot_refusal "not-a-checkout"
        [ ("root", root) ]
        (refused "not a checkout" (launch ~change:(in_tree root) w)))

(* A tree of its own for a boot, its state volume beside it: what the state
   volume holds once [run] is done with them. *)
let with_state (w : A.t) run =
  tree ~config:(A.project_file w.world.kb ~git_sync:false) ~git:false
    (fun root ->
      let state_home = Filename.concat (Filename.dirname root) "state" in
      Sys.mkdir state_home 0o755;
      run root (fun document ->
          Edit.set_at [ "stateHome" ] (str state_home) (in_tree root document));
      A.files_under state_home)

(* Where the shards of the resources' streams are, as a path of the tree. *)
let resources (w : A.t) =
  let one = A.stream_dir w (Resource (String.make 32 'a')) in
  A.in_tree w (Filename.dirname (Filename.dirname (Filename.dirname one)))

(* The directories an event file is refused in, as paths of the tree: each is
   no stream's. *)
let no_streams (w : A.t) =
  let at stream = A.in_tree w (A.stream_dir w stream) in
  let one = at (Resource (String.make 32 'a'))
  and other = at (Resource (String.make 32 'b')) in
  let conversation id = at (Conversation id) in
  let c = conversation "c-1" and d = conversation "c-2" in
  let folder = (A.layout ()).folder in
  List.iter
    (fun (what, a, b) ->
      Check.that
        (Printf.sprintf "the two %s are under two shards" what)
        (Filename.dirname a <> Filename.dirname b))
    [ ("resources", one, other); ("conversations", c, d) ];
  [
    resources w // "__system__";
    Filename.dirname other // Filename.basename one;
    Filename.dirname d // Filename.basename c;
    folder // "conversations/c-1";
    folder // "conversations/given";
    folder // "conversations";
    at (Principal (World.person_did w.world "grace"));
    at Vocabulary // "words";
    folder // "logs";
    folder;
  ]

(* Neither the issuer nor the gateway is there to be asked. *)
let misplaced_events (w : A.t) =
  let nobody = str (Printf.sprintf "http://127.0.0.1:%d" (Net.free_port ())) in
  let adas =
    Yojson.Safe.to_string
      (`Assoc
         [
           ("type", str "principal:profiled");
           ("userId", str (World.person_did w.world "ada"));
           ("version", `Int 1);
           ("payload", `Assoc [ ("name", str "Ada") ]);
           ("id", str (Fresh.uuid ()));
           ("timestamp", str "2026-01-01T00:00:00.000Z");
           ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
         ])
  in
  let refuses ~skip_rebuild ~number dir =
    let file = dir ^ "/" ^ A.event_file_name number in
    let state =
      with_state w (fun root change ->
          A.write_file (root // file) (adas ^ "\n");
          let left = A.files_under root in
          let output =
            refused file
              (launch
                 ~change:(fun document ->
                   Edit.set_at [ "skipRebuild" ] (`Bool skip_rebuild)
                     (Edit.set_at [ "gatewayUrl" ] nobody
                        (Edit.set_at [ "identity"; "issuer" ] nobody
                           (change document))))
                 w)
          in
          holds_boot_refusal "misplaced-events"
            [ ("root", root); ("file", file) ]
            output;
          Check.that
            (file ^ ": the tree is as it was")
            (A.files_under root = left))
    in
    Check.equal
      (file ^ ": the state volume")
      (strs [])
      (strs (List.map fst state))
  in
  List.iter (refuses ~skip_rebuild:false ~number:1) (no_streams w);
  let first = List.hd (no_streams w) in
  refuses ~skip_rebuild:true ~number:1 first;
  refuses ~skip_rebuild:false ~number:2 first

(* Files that are no misplaced events: in the folder, by their names, and
   outside it, whatever their names. *)
let other_files (w : A.t) =
  let folder = (A.layout ()).folder in
  ignore
    (with_state w (fun root change ->
         List.iter
           (fun file -> A.write_file (root // file) "kept\n")
           [
             folder // "notes.jsonl";
             resources w // "README.md";
             folder // "logs/events.jsonl";
             A.event_file_name 1;
             "exports/" ^ A.event_file_name 1;
           ];
         let second = Archivist.start (launch ~change w) in
         ignore (Archivist.stop second : int option))
      : (string * string) list)

let gateway_elsewhere (w : A.t) =
  let other =
    Protocol.kb_identity "plain scalars, and a version, which names nothing"
  in
  tree ~config:(A.project_file other ~git_sync:false) ~git:false (fun root ->
      let state_home = Filename.concat (Filename.dirname root) "state" in
      Sys.mkdir state_home 0o755;
      let output =
        refused "a gateway of another knowledge base"
          (launch
             ~change:(fun d ->
               Edit.set_at [ "stateHome" ] (str state_home) (in_tree root d))
             w)
      in
      holds_boot_refusal "gateway-elsewhere"
        [
          ("gateway", World.origin w.world);
          ("served", w.world.kb.resource);
          ("root", root);
          ("tree", other.resource);
          ("did", other.did);
        ]
        output;
      Check.equal "the state volume" (`List [])
        (`List
           (List.map
              (fun f -> `String f)
              (Array.to_list (Sys.readdir state_home))));
      Check.equal "the files in the tree's folder"
        (`List [ str (Filename.basename (A.layout ()).files.project_file.path) ])
        (`List
           (List.map
              (fun f -> `String f)
              (Array.to_list
                 (Sys.readdir (Filename.concat root (A.layout ()).folder))))))

let stops w =
  tree ~config:(A.project_file w.A.world.kb ~git_sync:false) ~git:false
    (fun root ->
      let second = Archivist.start (launch ~change:(in_tree root) w) in
      Check.equal "its exit code on SIGTERM" (`Int 0)
        (match Archivist.stop second with Some c -> `Int c | None -> `Null);
      Check.that "it serves no more"
        (Call.reach second.origin "GET" (Archivist.health_path ()) = None))

let tests implementations =
  with_archivist implementations "the Archivist's boot"
    ([
       case "answers /health without a token, naming the actors it hosts" health;
       case "answers 404, with no body, anywhere its API names no route" nowhere;
       case "is configured by a document the spec accepts" configured;
     ]
    @ List.map
        (fun (how, start) ->
          case (Printf.sprintf "refuses to start %s, saying why" how) (fun w ->
              let l, name, fill = start w in
              holds name fill (refused how l)))
        unstarted
    @ List.map
        (fun (what, change, fault) ->
          case (Printf.sprintf "refuses a document %s, naming the field" what)
            (fun w ->
              let output = refused what (launch ~change w) in
              holds ~fault "invalid" [] output;
              Check.that "the secret's value is not in its output"
                (not (Check.matches_re "hunter2" output))))
        broken
    @ [
        case "refuses to start without its service account" without_account;
        case
          "refuses a knowledge base that commits no project file, and so \
           declares no domain"
          no_project_file;
        case "refuses a knowledge base that syncs git and is not a checkout"
          not_a_checkout;
        case
          "refuses a tree that holds events where no stream is, naming the \
           file, before it asks anything or writes anything"
          misplaced_events;
        case
          "starts on a tree that keeps other files in its folder, and files \
           named as the event log's are outside it"
          other_files;
        case
          "refuses a gateway that serves another knowledge base than its tree, \
           naming both, and touches nothing of the tree"
          gateway_elsewhere;
        case "stops on SIGTERM with status 0, and serves no more" stops;
      ])
