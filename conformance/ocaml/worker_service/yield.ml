(* A yield job to a text format, end to end (WORKER-SERVICE.md
   § Generation): the one request it makes of its model, the resource it
   uploads, the link it commits from the source to what it made, the
   citations it commits on what it made, and its completion. *)

open Xynolog_conformance
open Support
open Case

(* What the first case asks for: the job whose prompt is kept as
   yield-markdown. *)
let markdown_job (w : W.t) =
  yield_job w.own ~source:case_source (params "yield-markdown")

(* The ids the cases below work out are worked out by the table's rule: the
   suite's own reckoning is held to every case of it. *)
let id_cases () =
  let module T = Xynolog_protocol.Tables.Annotations_id_cases in
  let cases = (Protocol.tables ()).annotations_id_cases.cases in
  Check.that "the table has cases" (cases <> []);
  let shown resource_id motivation anchor =
    Check.shown
      (`Assoc
         [
           ("resourceId", str resource_id);
           ("motivation", str (T.motivation_value motivation));
           ("anchor", str anchor);
         ])
  in
  List.iter
    (function
      | T.Derived c ->
          Check.equal
            (shown c.resource_id c.motivation c.anchor)
            (str c.id)
            (str
               (annotation_id_of ?body:c.body c.resource_id
                  (T.motivation_value c.motivation)
                  (str c.anchor)))
      | T.Refused c ->
          Check.that
            (shown c.resource_id c.motivation c.anchor
            ^ " is refused, its body holding a whole number past 2^53")
            (match
               annotation_id_of ~body:c.body c.resource_id
                 (T.motivation_value c.motivation)
                 (str c.anchor)
             with
            | exception Past_2_53 _ -> true
            | _ -> false))
    cases

let end_to_end (w : W.t) =
  let job = markdown_job w in
  Ollama.script w.ollama
    [
      (* Two claims whose words the mark wraps, one a sentence and one in the
         middle of its sentence; a bare mark, where its source's name reads;
         and one cited to a resource the context never showed. *)
      answer
        "[[res-ws-yield-source: Ada Lovelace published the first program in \
         1843]]. As [[res-ws-yield-source]] tells it, Charles Babbage designed \
         the engine in London. It was [[res-ws-yield-source: never built]]. \
         [[res-ws-not-in-the-context]]";
    ];
  let served = W.start w in
  let completion = settled served job in
  (* One generation, with the job's own temperature and length, and no
     format: the answer is the document. *)
  expect_shows w [ model ];
  expect_generations w.ollama [ generation model "yield-markdown" ];
  (* It reads nothing of the source: what it knows of it is in the job. *)
  expect_sequence served
    [
      "emit job:claim";
      "emit job:start";
      "POST /resources";
      "emit mark:commit";
      "emit mark:commit";
      "emit job:complete";
      "emit job:claim";
    ];
  Check.equal "the descriptions it read" (`List [])
    (strs (Dynarray.to_list w.own.descriptor_reads));
  (* The upload: the text without its marks, its bare mark the name the
     context gave its source, where the job said to store it, citing the job
     and its source. *)
  let content =
    "Ada Lovelace published the first program in 1843. As Notes on the engine \
     tells it, Charles Babbage designed the engine in London. It was never \
     built."
  in
  let upload = upload_of w in
  Check.equal "what it uploaded" (str content) (str upload.file);
  let fields, read = fields_of upload [ "instrument"; "entityTypes" ] in
  Check.equal "its upload's fields"
    (`Assoc
       [
         ("name", str "The Analytical Engine");
         ("format", str "text/markdown");
         ("storageUri", str "file://generated/analytical-engine.md");
         ("language", str "en");
         ("sourceResourceId", str case_source);
         ("generationPrompt", str "Write three sentences.");
         ("jobId", str job.id);
       ])
    fields;
  Check.equal "what its upload says it was made with, and its entity types"
    (`List [ W.instrument job; strs [ "Person" ] ])
    (`List read);
  Check.equal "who the gateway named its upload's principal"
    (str (W.did w.own))
    (str upload.principal);
  (* The roles of the worker's account, as its token carries them. *)
  Check.equal "the roles its upload carries"
    (str (String.concat "," (Protocol.worker_roles ())))
    (match upload.roles with Some roles -> str roles | None -> `Null);
  let yielded = upload.resource_id in
  (* First, on the source: a link to what was made of it, an annotation of
     the resource as a whole, and so anchored nowhere on it. Then, on what
     was made: each citation, linked to the resource it cites. A marked claim
     is the words the mark wrapped, which stay where it stood, and a bare
     mark's is the name put in its place; its annotation is a span's as a
     detection's is: a position and a quote of its words, with no context. *)
  let linked =
    `Assoc
      [
        ("type", str "SpecificResource");
        ("source", str yielded);
        ("purpose", str "linking");
      ]
  in
  let cited =
    `Assoc
      [
        ("type", str "SpecificResource");
        ("source", str case_source);
        ("purpose", str "linking");
      ]
  in
  let citation start stop exact =
    text_annotation yielded "linking"
      (annotation_id_of ~body:cited yielded "linking"
         (str (Printf.sprintf "%d:%d:%s" start stop exact)))
      ~start ~stop ~body:cited exact
  in
  Check.equal "what it committed"
    (`List
       [
         `Assoc
           [
             ("resourceId", str case_source);
             ("jobId", str job.id);
             done_with job;
             ( "annotations",
               `List
                 [
                   `Assoc
                     [
                       ("@context", str "http://www.w3.org/ns/anno.jsonld");
                       ("type", str "Annotation");
                       ( "id",
                         str
                           (annotation_id_of ~body:linked case_source "linking"
                              (str "")) );
                       ("motivation", str "linking");
                       ("target", `Assoc [ ("source", str case_source) ]);
                       ("body", linked);
                     ];
                 ] );
           ];
         `Assoc
           [
             ("resourceId", str yielded);
             ("jobId", str job.id);
             done_with job;
             ( "annotations",
               `List
                 [
                   citation 0 48
                     "Ada Lovelace published the first program in 1843";
                   citation 53 72 "Notes on the engine";
                   citation 137 148 "never built";
                 ] );
           ];
       ])
    (committed served);
  Check.equal "the cited name, where its citation stands"
    (str "Notes on the engine")
    (str (String.sub content 53 19));
  Check.equal "the cited claim, where its citation stands" (str "never built")
    (str (String.sub content 137 11));
  expect_progress served job
    [
      report job 5 (code "generating-resource");
      report job 95 (code "creating-resource");
      report job 100
        (code ~members:[ ("truncated", `Bool false) ] "complete-generated");
    ];
  Check.equal "its completion"
    (identified job
       [
         ( "result",
           `Assoc
             [
               ("resourceId", str yielded);
               ("resourceName", str "The Analytical Engine");
               ("truncated", `Bool false);
               ("citations", `Int 3);
               ("citationsDropped", `Int 1);
             ] );
       ])
    completion

(* The record's answer to the job's first commit is held past the first time
   the job says again where it stands. *)
let says_it_waits_for_the_record (w : W.t) =
  let job = markdown_job w in
  Ollama.script w.ollama [ answer "It was never built." ];
  let released, release = Eio.Promise.create () in
  let committed_at, committed = Eio.Promise.create () in
  w.own.hooks <-
    {
      w.own.hooks with
      commit =
        Some
          (fun _ ->
            Eio.Promise.resolve committed (Run.steady ());
            Eio.Promise.await released;
            None);
    };
  let served = W.start w in
  let committed_at =
    Run.eventually "the job's first commit" 20.0 (fun () ->
        Eio.Promise.peek committed_at)
  in
  let last =
    report job 100
      (code ~members:[ ("truncated", `Bool false) ] "complete-generated")
  in
  let every =
    float_of_int (Protocol.client_timing "inferenceHeartbeatMs") /. 1000.
  in
  ignore
    (W.emitted ~count:2 ~timeout:(every +. 5.)
       ~matches:(fun e -> Check.canonical e.payload = Check.canonical last)
       served "job:report-progress"
      : W.emitted);
  let waited = Run.steady () -. committed_at in
  Check.that
    (Printf.sprintf "it said so again %.1f s after it committed" waited)
    (waited >= every -. 0.5);
  Eio.Promise.resolve release ();
  ignore (settled served job : Yojson.Safe.t);
  expect_commits_count w 1;
  expect_progress served job
    [
      report job 5 (code "generating-resource");
      report job 95 (code "creating-resource");
      last;
      last;
    ]

let anchored (w : W.t) =
  let job = yield_job w.own ~source:case_source (params "yield-annotation") in
  let annotation_id =
    Check.at job.running [ "params"; "context"; "focus"; "annotation"; "id" ]
  in
  let written =
    "Charles Babbage\nCharles Babbage war ein englischer Mathematiker"
  in
  Ollama.script w.ollama
    [ Ollama.Answer { response = written; stop = Cut_off; usage = None } ];
  let served = W.start w in
  let completion = settled served job in
  (* Asked with no temperature or length, the job takes 0.7 and 500
     tokens. *)
  expect_generations w.ollama [ generation model "yield-annotation" ];
  let anchored members =
    identified job (("annotationId", annotation_id) :: members)
  in
  Check.equal "its start"
    (`List [ anchored [ ("yields", str "resource"); done_with job ] ])
    (`List (W.payloads served "job:start"));
  (* The annotation asked for the resource, so no other link is made, and
     with nothing cited nothing is committed. *)
  expect_sequence served
    [
      "emit job:claim";
      "emit job:start";
      "POST /resources";
      "emit job:complete";
      "emit job:claim";
    ];
  expect_commits_count w 0;
  let upload = upload_of w in
  Check.equal "what it uploaded" (str written) (str upload.file);
  let fields, made_with = fields_of upload [ "instrument" ] in
  Check.equal "its upload's fields"
    (`Assoc
       [
         ("name", str "Charles Babbage");
         ("format", str "text/plain");
         ("storageUri", str "file://generated/babbage.txt");
         ("language", str "de");
         ("sourceResourceId", str case_source);
         ("sourceAnnotationId", annotation_id);
         ("jobId", str job.id);
       ])
    fields;
  Check.equal "what its upload says it was made with"
    (`List [ W.instrument job ])
    (`List made_with);
  let said percentage message =
    anchored
      [
        ("percentage", `Int percentage);
        ( "progress",
          `Assoc
            [
              ("percentage", `Int percentage);
              ("message", message);
              ("annotationId", annotation_id);
            ] );
      ]
  in
  expect_progress served job
    [
      said 5 (code "generating-resource");
      said 95 (code "creating-resource");
      said 100
        (code ~members:[ ("truncated", `Bool true) ] "complete-generated");
    ];
  Check.equal "its completion"
    (anchored
       [
         ( "result",
           `Assoc
             [
               ("resourceId", str upload.resource_id);
               ("resourceName", str "Charles Babbage");
               ("truncated", `Bool true);
               ("citations", `Int 0);
               ("citationsDropped", `Int 0);
             ] );
       ])
    completion

let passage_source = "res-ws-passages"

(* The parameters kept as yield-markdown, their context holding a passage of
   [passage_source] found by each of the annotations [ids]. *)
let shown_passages_of ids =
  let passage id =
    `Assoc
      [
        ("text", str "A passage.");
        ("resourceId", str passage_source);
        ("resourceName", str "Letters");
        ("annotationId", str id);
        ("score", `Float 0.9);
      ]
  in
  let semantic = `Assoc [ ("similar", `List (List.map passage ids)) ] in
  match params "yield-markdown" with
  | `Assoc members ->
      `Assoc
        (List.map
           (function
             | "context", `Assoc context ->
                 ("context", `Assoc (("semanticContext", semantic) :: context))
             | other -> other)
           members)
  | other -> failwith ("no parameters: " ^ Check.shown other)

let cites_passages (w : W.t) =
  let marked = "ann-ws-marked" in
  let whole = "ann-ws-whole" in
  let gone = "ann-ws-gone" in
  let selector =
    `List
      [
        `Assoc
          [
            ("type", str "TextPositionSelector");
            ("start", `Int 7);
            ("end", `Int 22);
          ];
        `Assoc
          [
            ("type", str "TextQuoteSelector"); ("exact", str "Charles Babbage");
          ];
      ]
  in
  let recorded id target =
    `Assoc
      [
        ("@context", str "http://www.w3.org/ns/anno.jsonld");
        ("type", str "Annotation");
        ("id", str id);
        ("motivation", str "highlighting");
        ("target", `Assoc (("source", str passage_source) :: target));
        ("created", str "2026-01-01T00:00:00.000Z");
      ]
  in
  Hashtbl.replace w.own.recorded passage_source
    [
      recorded marked
        [ ("type", str "SpecificResource"); ("selector", selector) ];
      recorded whole [];
    ];
  let job =
    yield_job w.own ~source:case_source
      (shown_passages_of [ marked; whole; gone ])
  in
  let mark id claim = Printf.sprintf "[[%s/%s: %s]]" passage_source id claim in
  Ollama.script w.ollama
    [
      (* An annotation cited twice, one of a resource as a whole, one the
         record does not hold, cited twice too, and a claim that names one
         source twice. *)
      answer
        (String.concat ". "
           [
             mark marked "He designed it";
             mark marked "He drew it";
             mark whole "It was planned";
             mark gone "It was sold";
             Printf.sprintf "[[%s, %s: It was lost]]" passage_source
               passage_source;
             mark gone "It was gone";
           ]);
    ];
  let served = W.start w in
  let completion = settled served job in
  expect_sequence served
    [
      "emit job:claim";
      "emit job:start";
      "POST /resources";
      "emit mark:commit";
      "emit browse:annotation-requested";
      "emit browse:annotation-requested";
      "emit browse:annotation-requested";
      "emit mark:commit";
      "emit job:complete";
      "emit job:claim";
    ];
  let upload = upload_of w in
  Check.equal "what it uploaded"
    (str
       "He designed it. He drew it. It was planned. It was sold. It was lost. \
        It was gone")
    (str upload.file);
  (* Each annotation cited is read once, however many claims cite it. *)
  Check.equal "the annotations it read"
    (strs (List.sort compare [ marked; whole; gone ]))
    (strs
       (List.sort compare
          (List.map
             (fun p ->
               Check.equal "the resource whose annotation it read"
                 (str passage_source) (member "resourceId" p);
               text_of (member "annotationId" p))
             (W.payloads served "browse:annotation-requested"))));
  let body passage =
    `Assoc
      ([
         ("type", str "SpecificResource");
         ("source", str passage_source);
         ("purpose", str "linking");
       ]
      @ passage)
  in
  let citation start stop exact passage =
    let body = body passage in
    text_annotation upload.resource_id "linking"
      (annotation_id_of ~body upload.resource_id "linking"
         (str (Printf.sprintf "%d:%d:%s" start stop exact)))
      ~start ~stop ~body exact
  in
  let passage = [ ("selector", selector) ] in
  (match batches served with
  | `List [ _; citations ] ->
      Check.equal "its citations"
        (`List
           [
             citation 0 14 "He designed it" passage;
             citation 16 26 "He drew it" passage;
             citation 28 42 "It was planned" [];
             citation 44 55 "It was sold" [];
             citation 57 68 "It was lost" [];
             citation 70 81 "It was gone" [];
           ])
        citations
  | other ->
      failwith ("not a link and a batch of citations: " ^ Check.shown other));
  ignore
    (expect_logged served "citation-passage-unread"
       (let unread =
          [ ("resourceId", passage_source); ("annotationId", gone) ]
        in
        [ unread; unread ])
      : Yojson.Safe.t list);
  ignore
    (expect_logged served "citation-repeated"
       [ [ ("resourceId", passage_source) ] ]
      : Yojson.Safe.t list);
  Check.equal "its completion"
    (generated job upload ~cited:6 ~dropped:1 ~truncated:false)
    completion

(* Hold that a yield job asked its model nothing, uploaded nothing, and
   failed. *)
let made_nothing_of (w : W.t) served =
  expect_generations_count w 0;
  Check.equal "its uploads" (`Int 0) (`Int (List.length (uploads w)));
  expect_sequence served
    [ "emit job:claim"; "emit job:start"; "emit job:fail"; "emit job:claim" ]

let unsupported_format (w : W.t) =
  let job =
    yield_job w.own ~source:case_source
      (`Assoc
         [
           ("yields", str "resource");
           ("title", str "A page");
           ("storageUri", str "file://generated/page.html");
           ("outputMediaType", str "text/html");
           ( "context",
             `Assoc
               [
                 ( "focus",
                   `Assoc
                     [
                       ("kind", str "resource");
                       ("resource", source_descriptor case_source);
                     ] );
                 ("graph", `Assoc [ ("nodes", `List []); ("edges", `List []) ]);
                 ("metadata", `Assoc []);
               ] );
         ])
  in
  let served = W.start w in
  let failure, error = failure_of (settled ~channel:"job:fail" served job) in
  says "its error" error "text/html";
  (* No attempt changes what the service generates: none is spent on it
     again. *)
  Check.equal "its failure"
    (failed ~failure_class:"deterministic" ~will_retry:false job)
    failure;
  expect_shows w [];
  made_nothing_of w served

let no_object body (w : W.t) =
  let job = markdown_job w in
  Ollama.script w.ollama [ Ollama.Body body ];
  let served = W.start w in
  let failure, error = failure_of (settled ~channel:"job:fail" served job) in
  expect_generations w.ollama [ generation model "yield-markdown" ];
  Check.equal "its failure" (failed ~will_retry:true job) failure;
  says "its error" error
    (Support.error "unreadable"
       [ ("detail", detail "not-an-object" []); ("stopReason", "unknown") ]);
  Check.equal "its uploads" (`Int 0) (`Int (List.length (uploads w)));
  said_nothing served [ "job:complete" ]

let over_the_window (w : W.t) =
  (* The prompt kept as yield-markdown is 394 tokens, and the job asks for
     300 more: 694, one over this window. *)
  w.ollama.show <- Ollama.Context 693;
  let job = markdown_job w in
  let served = W.start w in
  let failure, error = failure_of (settled ~channel:"job:fail" served job) in
  Check.equal "its failure"
    (failed ~failure_class:"deterministic" ~will_retry:false job)
    failure;
  says "its error" error "693";
  expect_shows w [ model ];
  made_nothing_of w served

let fills_the_window (w : W.t) =
  w.ollama.show <- Ollama.Context 694;
  let job = markdown_job w in
  Ollama.script w.ollama [ answer "It was never built." ];
  let served = W.start w in
  ignore (settled served job : Yojson.Safe.t);
  expect_generations w.ollama
    [ generation ~context_length:694 model "yield-markdown" ]

let tests implementations =
  Case.test ~category:[]
    (case
       "works out the id of an annotation as \
        definitions/tables/annotations/id_cases.ml states it, case for case"
       (fun () -> ()))
    id_cases
  :: in_world implementations "yield" ~category:[ "a yield job" ]
       [
         case
           "generates from the gathered context, uploads what the model wrote \
            less its citation marks, links it from its source, and cites its \
            sources on it"
           end_to_end;
         case
           "says again where it stands as often as the timing table states, \
            while its commit waits for the record"
           says_it_waits_for_the_record;
         case
           "cites the passage of each annotation its model cites, read once, \
            and the resource alone where there is no passage to be had"
           cites_passages;
         case
           "names the annotation a job is anchored to on everything it says of \
            the job, binds what it made to that annotation, and says when the \
            model was cut off"
           anchored;
         case
           "fails as deterministic, having asked its model nothing and \
            uploaded nothing, a job for a format it does not generate"
           unsupported_format;
         case
           "fails a job whose provider answers what is no JSON, with no class, \
            and uploads nothing"
           (no_object "<html>");
         case
           "fails a job whose provider answers JSON that is no object, with no \
            class, and uploads nothing"
           (no_object "[]");
         case
           "fails as deterministic, having asked for no generation, a job \
            whose prompt and length are together over its model's window"
           over_the_window;
         case
           "asks for the generation of a job whose prompt and length exactly \
            fill its model's window"
           fills_the_window;
       ]
