(* What the weaver files share: a file's world, content to annotate, and the
   ways a knowledge base comes to hold a resource and an annotation, each
   through the Archivist, as a person, a service or a worker records; what
   the graph is to hold of the record's view; and a Weaver started again
   with an environment a case is about, exporting to a receiver of the
   case's own. *)

open Xynolog_conformance
module W = Weaver_world
module G = Graph_reader

let str s = `String s
let strs items = `List (List.map str items)
let mentions needle text = Re.execp (Re.compile (Re.str needle)) text

(* The world's Weaver, stopped when it runs: a Weaver that must refuse, or
   one started with another environment, would answer on its health
   port. *)
let stopped (w : W.t) = if w.weaver <> None then ignore (W.stop w : int option)

(* [cases] against one Weaver world, under [category]: the file's, made by
   its first case. *)
let in_world implementations file =
  let made =
    Suite.world ("weaver/" ^ file)
      ~make:(fun () -> W.create implementations)
      ~close:W.close
  in
  fun ~category cases ->
    List.map
      (fun (c : W.t Case.t) ->
        Case.test ~category c (fun () -> W.end_case made c.run))
      cases

let text = "The quick brown fox jumps over the lazy dog.\n"

(* Where [exact] begins in [text], in the UTF-16 units a selector counts:
   the text is ASCII, so each is a byte. *)
let start_of exact =
  match Re.exec_opt (Re.compile (Re.str exact)) text with
  | Some group -> Re.Group.start group 0
  | None -> failwith (exact ^ " is not in the text")

(* Upload a resource as a person: its id. *)
let uploaded ?by (w : W.t) name = W.uploaded w ?by name text

(* A target on [exact] in [resource_id]'s text, by where it is and what it
   quotes. *)
let target resource_id exact =
  let start = start_of exact in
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
                ("end", `Int (start + String.length exact));
              ];
            `Assoc [ ("type", str "TextQuoteSelector"); ("exact", str exact) ];
          ] );
    ]

let marked (who : Archivist_world.client) resource_id motivation exact =
  Yojson.Safe.Util.to_string
    (Check.at
       (Archivist_world.ask who "mark:create-request"
          (`Assoc
             [
               ("resourceId", str resource_id);
               ( "request",
                 `Assoc
                   [
                     ("motivation", str motivation);
                     ("target", target resource_id exact);
                   ] );
             ]))
       [ "annotationId" ])

(* A highlight of [exact], asked for by [who]: its id. *)
let highlighted who resource_id exact =
  marked who resource_id "highlighting" exact

(* A reference on [exact] that links nowhere yet, asked for by [who]: its
   id. *)
let referenced who resource_id exact = marked who resource_id "linking" exact

let tag value =
  `Assoc
    [
      ("type", str "TextualBody");
      ("value", str value);
      ("purpose", str "tagging");
    ]

let link source =
  `Assoc
    [
      ("type", str "SpecificResource");
      ("source", str source);
      ("purpose", str "linking");
    ]

(* Add [items] to an annotation's body, as [who] asks, with something the
   annotation was not made with. *)
let bound (who : Archivist_world.client) resource_id annotation_id items =
  ignore
    (Archivist_world.ask who "bind:update-body"
       (`Assoc
          [
            ("resourceId", str resource_id);
            ("annotationId", str annotation_id);
            ("instrument", `List [ `Assoc [ ("name", str "A pencil") ] ]);
            ( "operations",
              `List
                (List.map
                   (fun item -> `Assoc [ ("op", str "add"); ("item", item) ])
                   items) );
          ])
      : Yojson.Safe.t)

(* An annotation as a worker sends one whole. *)
let whole resource_id exact =
  `Assoc
    [
      ("@context", str "http://www.w3.org/ns/anno.jsonld");
      ("type", str "Annotation");
      ("id", str (Fresh.hex 16));
      ("motivation", str "highlighting");
      ("target", target resource_id exact);
      ("created", str "2026-01-01T00:00:00.000Z");
      ("modified", str "2026-01-01T00:00:00.000Z");
    ]

let id_of annotation = Yojson.Safe.Util.to_string (Check.at annotation [ "id" ])

(* Return once the record has a name for [who]: a person's, which the gateway
   says when they write, or one a service said of itself. *)
let named (w : W.t) (who : Archivist_world.client) =
  Run.eventually ("a name recorded for " ^ who.did) 10.0 (fun () ->
      if
        List.exists
          (fun event ->
            Check.at event [ "type" ] = str "principal:profiled"
            && Check.at event [ "userId" ] = str who.did)
          (Archivist_world.stored w.kb Archivist_world.system)
      then Some ()
      else None)

(* What a worker says it made its annotations with. *)
let instrument =
  `List
    [
      `Assoc
        [
          ("name", str "gemma2:27b");
          ("provider", str "ollama");
          ("settings", `Assoc [ ("temperature", `Int 0) ]);
        ];
    ]

(* Work [requester] asked [worker] for: the dispatcher records the job as
   the worker's, and the worker commits [annotation] citing it, made with
   [instrument]. The worker sends the write; the record says who asked. *)
let delegated (w : W.t) (requester : Archivist_world.client)
    (worker : Archivist_world.client) resource_id annotation =
  let job_id = Fresh.job_id () in
  let dispatcher = Archivist_world.sidecar w.kb "dispatcher" in
  Archivist_world.emit dispatcher "job:assign"
    (`Assoc
       [
         ("jobId", str job_id);
         ("jobType", str "mark");
         ("resourceId", str resource_id);
         ("holder", str worker.did);
         ("requester", str requester.did);
       ]);
  ignore
    (Run.eventually "the assignment to be recorded" 10.0 (fun () ->
         List.find_opt
           (fun event ->
             Protocol.at event [ "payload"; "jobId" ] = Some (str job_id))
           (W.recorded w resource_id "job:assigned"))
      : Yojson.Safe.t);
  ignore
    (Archivist_world.ask worker "mark:commit"
       (`Assoc
          [
            ("resourceId", str resource_id);
            ("jobId", str job_id);
            ("instrument", instrument);
            ("annotations", `List [ annotation ]);
          ])
      : Yojson.Safe.t)

(* ── The graph against the record ───────────────────────────────────── *)

let by_id annotations =
  List.sort (fun a b -> compare (id_of a) (id_of b)) annotations

let ids annotations = List.sort compare (List.map id_of annotations)

(* The annotations the record's view holds of a resource. *)
let viewed (w : W.t) resource_id =
  Check.list (W.view w resource_id) [ "annotations"; "annotations" ]

(* Whether the graph holds, for [id], what it is to hold of the record's
   view: its annotations, and the resource's name, who it is by and whether
   it is archived. *)
let as_the_record_says (w : W.t) id =
  let view = W.view w id in
  Check.equal
    (id ^ "'s annotations in the graph")
    (`List (by_id (List.map Graph_codec.intended (viewed w id))))
    (`List (by_id (G.annotations_on w.graph id)));
  let intended = Graph_codec.intended_resource (Check.at view [ "resource" ]) in
  match G.resource w.graph id with
  | None -> failwith ("the graph holds no resource " ^ id)
  | Some held ->
      Check.matching (id ^ " in the graph")
        [
          ("name", Check.at intended [ "name" ]);
          ("wasAttributedTo", Check.at intended [ "wasAttributedTo" ]);
          ("archived", Check.at intended [ "archived" ]);
        ]
        held

(* A reconcile's summary, as the health reports it. *)
let summary health = Check.at health [ "reconcile"; "summary" ]

let count health name =
  Yojson.Safe.Util.to_int (Check.at (summary health) [ name ])

(* ── What it exports ────────────────────────────────────────────────── *)

(* The name of the span of a weave:applied it signals. *)
let signalled () =
  Protocol.span_name "bus.emit:{channel}" [ ("channel", "weave:applied") ]

(* The span of a weave:applied it signalled, once [otlp] has received it. *)
let signal_span (otlp : Otlp.t) =
  Run.eventually "the span of a mark it signalled" 15.0 (fun () ->
      Dynarray.find_opt
        (fun (s : Otlp.span) -> s.name = signalled ())
        otlp.spans)

(* The names of the metrics [otlp] has received. *)
let metric_names (otlp : Otlp.t) =
  strs (List.map fst (Dynarray.to_list otlp.metrics))

(* [run], with a receiver of its own, once the world's Weaver, started again
   with [env] beside its own (a variable with a value is set, one with none
   left unset), has had its traffic: what it asks of the record as it
   starts, a highlight recorded for the case that it is delivered and
   applies, and the weave:applied it then signals. It is stopped before its
   receiver is closed: an export that finds no receiver is tried again, and
   holds the next case up. *)
let with_env (w : W.t) env run =
  let otlp = Otlp.start () in
  Fun.protect ~finally:(fun () ->
      stopped w;
      Otlp.close otlp)
  @@ fun () ->
  stopped w;
  W.start w
    ~launch:
      {
        w.base with
        env =
          w.base.env
          @ List.filter_map
              (fun (name, value) -> Option.map (fun v -> (name, v)) value)
              (env otlp);
      };
  let id = uploaded w "Told of" in
  ignore (highlighted (W.person w "grace") id "quick" : string);
  W.caught_up w [ id ];
  run otlp

(* The variable that has the Weaver export to [otlp]. *)
let endpoint (otlp : Otlp.t) =
  ("OTEL_EXPORTER_OTLP_ENDPOINT", Some otlp.endpoint)
