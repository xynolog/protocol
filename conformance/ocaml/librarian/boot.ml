(* How a Librarian starts, answers for itself and stops
   (LIBRARIAN.md § Settings, § Boot, § Health, § Stopping): what its health
   reports, also once a store or a model has failed it, that it stops cleanly, every setting it refuses to start without
   or refuses the value of, that it refuses to start where its settings name
   another knowledge base than the one at its gateway, and that it gives up
   when the gateway does not answer.

   A case that must see a Librarian refuse stops the world's, since both are
   given one health port; a case that needs the world's starts it again. *)

open Xynolog_conformance
open Support

(* A knowledge base the gateway does not serve, which a Librarian's settings
   are made to name. *)
let elsewhere () = Protocol.kb_identity "a comment is not part of the value"
let names setting output = Check.contains_text "its output" setting output

(* Each way a Librarian's settings can be ones it refuses to start on: how,
   the member of its document changed (taken away where no value is given),
   and what its output is held to. *)
let refused_settings () =
  let invalid how path value fault =
    ( how,
      path,
      value,
      Boot_refusals.holds ~line:true ~fault ~service:Librarian
        ~schema:"LibrarianConfig" "invalid" [] )
  in
  let without how path =
    invalid how path None (Boot_refusals.lacks (String.concat "." path))
  in
  [
    without "without the knowledge base it serves" [ "kb" ];
    without "without the gateway's address" [ "gatewayUrl" ];
    without "without the issuer" [ "identity"; "issuer" ];
    without "without the Archivist's address" [ "archivist" ];
    without "without a graph database" [ "graph" ];
    without "without a vector database" [ "vectors" ];
    without "without an embedding provider" [ "embedding" ];
    without "without the Matcher's model" [ "matcher" ];
    without "without the Gatherer's model" [ "gatherer" ];
    (* A store in one process's memory could not be shared with the service
       that writes it. *)
    ( "on a graph that lives in one process's memory",
      [ "graph" ],
      Some (`Assoc [ ("type", `String "memory") ]),
      names "graph.type is memory" );
    ( "on a vector index that lives in one process's memory",
      [ "vectors" ],
      Some (`Assoc [ ("type", `String "memory") ]),
      names "vectors.type is memory" );
    (* A gather's two waits, for the graph and for the vectors, must both end
       before a worker that holds a job is called stalled. *)
    ( "on a settle bound as long as the stall of a held job",
      [ "gather"; "settleTimeoutMs" ],
      Some (`Int (Protocol.client_timing "heldJobStallMs")),
      names "gather.settleTimeoutMs must be less than" );
    invalid "on a settle bound of no time at all"
      [ "gather"; "settleTimeoutMs" ]
      (Some (`Int 0))
      (Boot_refusals.malformed "gather.settleTimeoutMs");
  ]

(* A Librarian launched as [launch] refused to start, and its output is what
   [held] holds it to. *)
let refuses ?timeout (w : W.t) launch held =
  let code, output = W.refused ?timeout w launch in
  let output = String.concat "\n" output in
  Check.that ("it exited saying nothing is wrong:\n" ^ output) (code <> Some 0);
  held output

(* What a Librarian that has just started answers, with how the last thing it
   asked of its vector index, its embedding model and the Gatherer's model
   ended. *)
let health_where (w : W.t) ?(vectors = "answered") ?(embedding = "unasked")
    ?(gatherer = "unasked") () =
  `Assoc
    [
      ("status", `String "ok");
      ("kb", `String w.kb.world.kb.did);
      ("actors", `List [ `String "matcher"; `String "gatherer" ]);
      ("stream", `String "open");
      ( "stores",
        `Assoc [ ("graph", `String "answered"); ("vectors", `String vectors) ]
      );
      ( "models",
        `Assoc
          [
            ("embedding", `String embedding);
            ("matcher", `String "unasked");
            ("gatherer", `String gatherer);
          ] );
    ]

let health (w : W.t) =
  (* Only a Librarian that has just started has asked its models nothing. *)
  W.restart_librarian w;
  Check.equal "its health" (health_where w ()) (W.health w)

(* A search no name matches, which is asked of the embedding model and then
   of the index. *)
let by_meaning (w : W.t) =
  ignore
    (W.answered w "match:resources-requested"
       (`Assoc [ ("search", `String "Eider down lines the nest") ])
      : Yojson.Safe.t)

let health_of_models (w : W.t) =
  let resource = W.created w tide ~name:"Salt marsh" in
  W.ready w [ resource ];
  W.restart_librarian w;
  w.embedder.choose <- Some (fun _ -> Some (Ollama_embed.Fails (500, "{}")));
  by_meaning w;
  Check.equal "its health once its embedding model has failed"
    (health_where w ~embedding:"failed" ())
    (W.health w);
  w.embedder.choose <- None;
  by_meaning w;
  Check.equal "its health once its embedding model has answered again"
    (health_where w ~embedding:"answered" ())
    (W.health w);
  let summarized () =
    ignore
      (W.answered w "gather:resource-requested"
         (`Assoc
            [
              ("resourceId", `String resource);
              ( "options",
                `Assoc
                  [
                    ("depth", `Int 1);
                    ("maxResources", `Int 1);
                    ("includeContent", `Bool false);
                    ("includeSummary", `Bool true);
                  ] );
            ])
        : Yojson.Safe.t)
  in
  Ollama.script w.gatherer [ fails ];
  summarized ();
  Check.equal "its health once the Gatherer's model has failed"
    (health_where w ~embedding:"answered" ~gatherer:"failed" ())
    (W.health w);
  Ollama.script w.gatherer
    [ answer "A marsh that floods."; answer {|[{"suggestion":"Read on"}]|} ];
  summarized ();
  Check.equal "its health once the Gatherer's model has answered again"
    (health_where w ~embedding:"answered" ~gatherer:"answered" ())
    (W.health w)

let health_of_index (w : W.t) =
  W.restart_librarian w
    ~launch:
      (W.with_variable w Qdrant.token_variable
         (Some
            (Qdrant.minted w.stores.vectors.key
               (Qdrant.claims (other_kb ()) "librarian"))));
  Fun.protect
    ~finally:(fun () -> W.restart_librarian w)
    (fun () ->
      by_meaning w;
      Check.equal "its health once its index has refused it"
        (health_where w ~vectors:"failed" ~embedding:"answered" ())
        (W.health w))

let stops (w : W.t) =
  W.running_librarian w;
  Check.that "it exits with 0" (W.stop_librarian w = Some 0);
  W.start_librarian w

let refuses_settings (_, path, value, held) (w : W.t) =
  refuses w (W.changed w path value) held

let refuses_without variable (w : W.t) =
  refuses w (W.with_variable w variable None) (names variable)

(* A Librarian whose document names [variable] by [member], started with
   that variable unset, refuses naming the member, and never the variable:
   a secret written where its variable's name belongs is a value found in
   the document. *)
let refuses_without_secret ~member variable (w : W.t) =
  let code, output = W.refused w (W.with_variable w variable None) in
  let output = String.concat "\n" output in
  Check.that ("it exited saying nothing is wrong:\n" ^ output) (code <> Some 0);
  Check.contains_text "its output" member output;
  Check.that
    (Printf.sprintf "its output names the variable %s:\n%s" variable output)
    (not (Re.execp (Re.compile (Re.str variable)) output))

let refuses_another_kb (w : W.t) =
  let other = elsewhere () in
  let code, output =
    W.refused w
      (W.changed w [ "kb" ]
         (Some
            (`Assoc
               [
                 ("name", `String other.name); ("domain", `String other.domain);
               ])))
  in
  let output = String.concat "\n" output in
  Check.that "it exited saying something is wrong" (code <> Some 0);
  Check.contains_text "its output" w.kb.world.kb.did output;
  Check.contains_text "its output" other.did output

(* ── A model that holds no reply to a schema ────────────────────────── *)

let anthropic_key = "LIBRARIAN_ANTHROPIC_KEY"
let claude = "claude-sonnet-5"

(* Run [body] with the world's launch, the Matcher's model changed to one of a
   stand-in Anthropic that says whether it holds a reply to a schema as
   [structured_outputs] does. *)
let on_anthropic (w : W.t) ~structured_outputs body =
  let api_key = "a-key-of-the-stand-in" in
  let provider =
    Anthropic.start ~api_key ~models:[ claude ]
      ~facts:
        {
          max_input_tokens = 200_000;
          max_output_tokens = 64_000;
          structured_outputs;
        }
      ()
  in
  Fun.protect
    ~finally:(fun () -> Anthropic.close provider)
    (fun () ->
      let launch =
        W.changed w [ "matcher" ]
          (Some
             (`Assoc
                [
                  ( "engine",
                    `Assoc
                      [
                        ("provider", `String "anthropic");
                        ("model", `String claude);
                      ] );
                  ("baseUrl", `String provider.origin);
                  ("apiKeyEnv", `String anthropic_key);
                ]))
      in
      body provider { launch with env = (anthropic_key, api_key) :: launch.env };
      Check.that "it made no generation"
        (Dynarray.length provider.generations = 0);
      Check.that "it asked the stand-in nothing it does not serve"
        (Dynarray.length provider.violations = 0))

let refuses_model_without_schemas (w : W.t) =
  on_anthropic w ~structured_outputs:false (fun _ launch ->
      refuses w launch (names ("matcher.engine.model is " ^ claude)))

let starts_on_a_model_unheard_of (w : W.t) =
  on_anthropic w ~structured_outputs:true (fun provider launch ->
      provider.models_refusal <- Some { status = 403; headers = [] };
      Fun.protect
        ~finally:(fun () -> W.restart_librarian w)
        (fun () ->
          W.restart_librarian w ~launch;
          Check.equal "its health" (health_where w ()) (W.health w);
          Check.that "its log says it does not know"
            (List.exists
               (mentions "not known whether a model holds a reply to a schema")
               (W.output w))))

let gives_up (w : W.t) =
  (* A port nothing listens on. A Librarian signs in once, then ends. *)
  refuses ~timeout:120.0 w
    (W.changed w [ "gatewayUrl" ] (Some (`String "http://127.0.0.1:9")))
    (names "127.0.0.1:9")

let tests implementations =
  let world = world_of "boot" implementations in
  let category = [ "a Librarian, as a process" ] in
  let refusing =
    category @ [ "started on settings or an environment it cannot run on" ]
  in
  let case ?(category = category) ?(max_duration = 120.0) name body =
    Testo.create ~category ~max_duration name (fun () -> W.end_case world body)
  in
  [
    case
      "answers at its health port for itself: the knowledge base it serves, \
       the two actors it runs, its stream, and how the last thing it asked of \
       each store and model ended"
      health;
    case ~max_duration:180.0
      "says in its health that a model failed the last thing it was asked, \
       until the model next answers, and that it is ok all the same"
      health_of_models;
    case ~max_duration:180.0
      "says in its health that its index failed the last thing it was asked, \
       and that it is ok all the same"
      health_of_index;
    case "stops when it is told to, and says nothing is wrong by its exit" stops;
  ]
  @ List.map
      (fun ((how, _, _, _) as refused) ->
        case ~category:refusing
          (Printf.sprintf "refuses to start %s, and names the setting" how)
          (refuses_settings refused))
      (refused_settings ())
  @ List.map
      (fun variable ->
        case ~category:refusing
          (Printf.sprintf
             "refuses to start without %s, half of its service account, and \
              names it"
             variable)
          (refuses_without variable))
      [ "XYNOLOG_OIDC_CLIENT_ID"; "XYNOLOG_OIDC_CLIENT_SECRET" ]
  @ [
      case ~category:refusing
        "refuses to start without the graph database's password, and names the \
         member of its settings that names the variable, never the variable"
        (refuses_without_secret ~member:"graph.passwordEnv" W.graph_password);
      case ~category:refusing
        "refuses to start without its token for the vector index, and names \
         the member of its settings that names the variable, never the \
         variable"
        (refuses_without_secret ~member:"vectors.tokenEnv" Qdrant.token_variable);
      case ~category:refusing
        "refuses to start on settings that name another knowledge base than \
         the one at its gateway, and names both"
        refuses_another_kb;
      case ~category:refusing
        "refuses to start on a model whose provider says it holds no reply to \
         a schema, and names the setting"
        refuses_model_without_schemas;
      case
        "starts when a provider does not say whether its model holds a reply \
         to a schema, and says in its log that it does not know"
        starts_on_a_model_unheard_of;
      case ~category:refusing ~max_duration:150.0
        "gives up, and exits saying where it was told the gateway is, when the \
         gateway does not answer"
        gives_up;
    ]
