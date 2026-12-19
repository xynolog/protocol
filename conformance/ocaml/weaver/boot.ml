(* How a Weaver starts, answers for itself and stops
   (WEAVER.md § Settings, § Boot, § Health, § Stopping): what its health
   reports, the settings it refuses to start on, what it refuses to start
   without, that it refuses to start where its settings name another
   knowledge base than the one at its gateway, and that a gateway it cannot
   reach ends it. A refusal `boot` of definitions/tables/weaver/messages.ml
   states is held to its words, which are
   definitions/tables/service_environment/boot_refusals.ml's, and any other to
   what WEAVER.md says of it, and not to any words. *)

open Xynolog_conformance
open Support

(* A knowledge base the gateway does not serve, which a Weaver's settings
   are made to name. *)
let elsewhere () = Protocol.kb_identity "a comment is not part of the value"

(* The members of a reconcile's summary, as WeaverHealth states them. *)
let summary_members () =
  match Protocol.json_of "weaver/WeaverHealth.json" with
  | Some schema ->
      List.sort compare
        (Yojson.Safe.Util.keys
           (Check.at schema
              [
                "properties"; "reconcile"; "properties"; "summary"; "properties";
              ]))
  | None -> failwith "specs/src/weaver has no WeaverHealth"

let reports_its_health (w : W.t) =
  let id = uploaded w "Counted" in
  W.caught_up w [ id ];
  W.restart w;
  let health = W.health w in
  Check.equal "its status" (str "ok") (Check.at health [ "status" ]);
  Check.equal "the knowledge base it serves" (str w.kb.world.kb.did)
    (Check.at health [ "kb" ]);
  Check.equal "how it follows the record"
    (`Assoc
       [
         ("sweep", str "done");
         ("stopped", `Int 0);
         ("refused", `Int 0);
         ("streamDrops", `Int 0);
       ])
    (Check.at health [ "following" ]);
  Check.equal "how its reconcile ended" (str "done")
    (Check.at health [ "reconcile"; "phase" ]);
  Check.equal "what its reconcile's summary counts"
    (`List (List.map str (summary_members ())))
    (`List
       (List.map str
          (List.sort compare (Yojson.Safe.Util.keys (summary health)))));
  Check.that "its reconcile checked at least one resource"
    (count health "resourcesChecked" >= 1)

let stops_cleanly (w : W.t) =
  Check.that "it exits with 0" (W.stop w = Some 0);
  W.start w

(* A Weaver launched as [launch], with [args] after its command when given,
   refuses to start: not with 0, and its output says each of [said]. Each
   of [launches] is one such Weaver, started in turn. The world's Weaver is
   started again after. *)
let refuses_each ?timeout (w : W.t) launches =
  stopped w;
  Fun.protect
    ~finally:(fun () -> W.start w)
    (fun () ->
      List.iter
        (fun (what, args, launch, said) ->
          let code, output = W.refused ?timeout ?args w launch in
          Check.that
            (Printf.sprintf "%s: it exits with other than 0:\n%s" what output)
            (code <> Some 0);
          List.iter (fun s -> s output) said)
        launches)

let refuses ?timeout ?args (w : W.t) launch said =
  refuses_each ?timeout w [ ("a Weaver that must refuse", args, launch, said) ]

let contains needle output = Check.contains_text "its output" needle output

let matches pattern output =
  Check.that
    (Printf.sprintf "its output matches /%s/:\n%s" pattern output)
    (Check.matches_re pattern output)

(* It says the refusal [name], in its line. *)
let says ?fault name fill =
  Boot_refusals.holds ~line:true ?fault ~service:Weaver ~schema:"WeaverConfig"
    name fill

(* Its document's first fault is the member at [way], which it lacks. *)
let lacks way = says ~fault:(Boot_refusals.lacks way) "invalid" []

let never value output =
  Check.that
    (Printf.sprintf "its output never says %S:\n%s" value output)
    (not (mentions value output))

(* ── Its settings (WEAVER.md § Settings) ────────────────────────────── *)

(* A path of the case's own in the temporary directory, which names no
   file yet. *)
let unused_path () =
  Filename.concat
    (Filename.get_temp_dir_name ())
    (Printf.sprintf "conformance-weaver-%s.json" (Fresh.uuid ()))

let without_config (w : W.t) =
  refuses_each w
    [
      ( "started with no --config",
        Some (fun _ -> []),
        w.base,
        [ says "unnamed" [] ] );
      ( "started with --config and no path",
        Some (fun _ -> [ "--config" ]),
        w.base,
        [ says "unnamed" [] ] );
    ]

let unreadable (w : W.t) =
  let path = unused_path () in
  refuses
    ~args:(fun _ -> [ "--config"; path ])
    w w.base
    [ says "unreadable" [ ("path", path) ] ]

let not_json (w : W.t) =
  let path = unused_path () in
  Out_channel.with_open_bin path (fun out ->
      output_string out "gatewayUrl = \"http://gateway\"\n");
  Fun.protect
    ~finally:(fun () -> Sys.remove path)
    (fun () ->
      refuses
        ~args:(fun _ -> [ "--config"; path ])
        w w.base
        [ says "not-json" [ ("path", path) ] ])

let lacking_a_member (w : W.t) =
  refuses w
    { w.base with document = Edit.remove_at [ "gatewayUrl" ] w.base.document }
    [ lacks "gatewayUrl" ]

(* A password written where the name of its variable belongs is a value of
   the document: the refusal names the member the document lacks, and never
   says the password. *)
let password_in_the_document (w : W.t) =
  let password = "a-password-" ^ Fresh.hex 8 in
  refuses w
    {
      w.base with
      document =
        w.base.document
        |> Edit.remove_at [ "graph"; "passwordEnv" ]
        |> Edit.set_at [ "graph"; "password" ] (str password);
    }
    [ lacks "graph.passwordEnv"; never password ]

let tests implementations =
  in_world implementations "boot"
    ~category:[ "a Weaver, as a process" ]
    [
      Case.case
        "reports at its health port the knowledge base it serves, how it \
         follows the record and how its reconcile ended"
        reports_its_health;
      Case.case
        "stops when it is told to, and says nothing is wrong by its exit"
        stops_cleanly;
      Case.case
        "refuses to start without --config naming its document, and says so"
        without_config;
      Case.case "refuses to start on a path it cannot read, and names the path"
        unreadable;
      Case.case
        "refuses to start on a document that is not JSON, and names the path"
        not_json;
      Case.case
        "refuses to start on a document without a member its schema requires, \
         and names the member"
        lacking_a_member;
      Case.case
        "refuses to start on a document that is not its schema's without \
         saying a value found there: a password written where its variable's \
         name belongs"
        password_in_the_document;
      Case.case
        "refuses to start without its service account, and names what is \
         missing" (fun w ->
          refuses_each w
            (List.map
               (fun variable ->
                 ( "without " ^ variable,
                   None,
                   W.with_variable w variable None,
                   [ says "no-service-account" [ ("missing", variable) ] ] ))
               [ "XYNOLOG_OIDC_CLIENT_ID"; "XYNOLOG_OIDC_CLIENT_SECRET" ]));
      Case.case
        "refuses to start without the graph database's password, and names the \
         variable its settings name" (fun w ->
          refuses w
            (W.with_variable w W.graph_password None)
            [
              says "unset"
                [ ("field", "/graph/passwordEnv"); ("name", W.graph_password) ];
            ]);
      Case.case
        "refuses a graph that lives in one process's memory: it could not be \
         shared with a reader" (fun w ->
          refuses w
            (W.changed w [ "graph" ] (`Assoc [ ("type", str "memory") ]))
            [ matches "memory" ]);
      Case.case
        "refuses to start on settings that name another knowledge base than \
         the one at its gateway, and names both" (fun w ->
          let other = elsewhere () in
          refuses w
            (W.changed w [ "kb" ]
               (`Assoc
                  [ ("name", str other.name); ("domain", str other.domain) ]))
            [ contains w.kb.world.kb.did; contains other.did ]);
      Case.case ~timeout:120.0
        "gives up, and exits saying why, when the gateway it is told of does \
         not answer" (fun w ->
          (* A port nothing listens on. A Weaver signs in once, then ends. *)
          refuses ~timeout:110.0 w
            (W.changed w [ "gatewayUrl" ] (str "http://127.0.0.1:9"))
            [ matches {|127\.0\.0\.1:9|} ]);
    ]
