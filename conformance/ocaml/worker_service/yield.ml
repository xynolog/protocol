(* A yield job to a text format, end to end (WORKER-SERVICE.md
   § Generation): the one request it makes of its model, the resource it
   uploads, the citations it commits on what it made, and its completion. *)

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
               (Annotation_id.derived ?body:c.body c.resource_id
                  (T.motivation_value c.motivation)
                  (str c.anchor)))
      | T.Refused c ->
          Check.that
            (shown c.resource_id c.motivation c.anchor
            ^ " is refused, its body holding a whole number past 2^53")
            (match
               Annotation_id.derived ~body:c.body c.resource_id
                 (T.motivation_value c.motivation)
                 (str c.anchor)
             with
            | exception Annotation_id.Past_2_53 _ -> true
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
      "POST /resources";
      "emit mark:commit";
      "emit job:settle";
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
         ("attempt", str "1");
         ("name", str "The Analytical Engine");
         ("format", str "text/markdown");
         ("storageUri", str "file://generated/analytical-engine.md");
         ("language", str "en-US");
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
  let yielded = upload.resource_id in
  (* On what was made, each citation, linked to the resource it cites. A
     marked claim is the words the mark wrapped, which stay where it stood, and
     a bare mark's is the name put in its place; its annotation is a span's as
     a detection's is: a position and a quote of its words, with no context.
     The link from the source is the record's to make. *)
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
      (Annotation_id.derived ~body:cited yielded "linking"
         (str (Printf.sprintf "%d:%d:%s" start stop exact)))
      ~start ~stop ~body:cited exact
  in
  Check.equal "what it committed"
    (`List
       [
         `Assoc
           [
             ("resourceId", str yielded);
             ("jobId", str job.id);
             ("attempt", `Int job.attempt);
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
    (generated job ~cited:3 ~dropped:1 ~truncated:false)
    completion

(* The model's answer is held past the first time the job says again where it
   stands. *)
let says_it_still_writes (w : W.t) =
  let job = markdown_job w in
  Ollama.script w.ollama [ Hold ];
  let served = W.start w in
  Ollama.asked w.ollama 1;
  let asked = Run.steady () in
  let generating = report job 5 (code "generating-resource") in
  let every =
    float_of_int (Protocol.client_timing "inferenceHeartbeatMs") /. 1000.
  in
  ignore
    (W.emitted ~count:2 ~timeout:(every +. 5.)
       ~matches:(fun e ->
         Check.canonical e.payload = Check.canonical generating)
       served "job:report-progress"
      : W.emitted);
  let waited = Run.steady () -. asked in
  Check.that
    (Printf.sprintf "it said so again %.1f s after it asked" waited)
    (waited >= every -. 0.5);
  Ollama.release w.ollama "It was never built.";
  ignore (settled served job : Yojson.Safe.t);
  expect_progress served job
    [
      generating;
      generating;
      report job 95 (code "creating-resource");
      report job 100
        (code ~members:[ ("truncated", `Bool false) ] "complete-generated");
    ]

(* The record's answer to the job's citation is held past the first time the job
   says again where it stands. *)
let says_it_waits_for_the_record (w : W.t) =
  let job = markdown_job w in
  Ollama.script w.ollama
    [ answer (Printf.sprintf "[[%s: It was never built]]." case_source) ];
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
    Run.eventually "the job's commit" 20.0 (fun () ->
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
  let annotation_id = Check.at job.running [ "params"; "annotationId" ] in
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
  (* With nothing cited nothing is committed. *)
  expect_sequence served yielded;
  expect_commits_count w 0;
  let upload = upload_of w in
  Check.equal "what it uploaded" (str written) (str upload.file);
  let fields, made_with = fields_of upload [ "instrument" ] in
  Check.equal "its upload's fields"
    (`Assoc
       [
         ("attempt", str "1");
         ("name", str "Charles Babbage");
         ("format", str "text/plain");
         ("storageUri", str "file://generated/babbage.txt");
         ("language", str "de-CH");
         ("sourceResourceId", str case_source);
         ("sourceAnnotationId", annotation_id);
         ("jobId", str job.id);
       ])
    fields;
  Check.equal "what its upload says it was made with"
    (`List [ W.instrument job ])
    (`List made_with);
  expect_progress served job
    [
      report job 5 (code "generating-resource");
      report job 95 (code "creating-resource");
      report job 100
        (code ~members:[ ("truncated", `Bool true) ] "complete-generated");
    ];
  Check.equal "its completion" (generated job ~truncated:true) completion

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
      "POST /resources";
      "emit browse:annotation-requested";
      "emit browse:annotation-requested";
      "emit browse:annotation-requested";
      "emit mark:commit";
      "emit job:settle";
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
      (Annotation_id.derived ~body upload.resource_id "linking"
         (str (Printf.sprintf "%d:%d:%s" start stop exact)))
      ~start ~stop ~body exact
  in
  let passage = [ ("selector", selector) ] in
  (match batches served with
  | `List [ citations ] ->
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
  | other -> failwith ("not one batch of citations: " ^ Check.shown other));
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
    (generated job ~cited:6 ~dropped:1 ~truncated:false)
    completion

(* Hold that a yield job asked its model nothing, uploaded nothing, and
   failed. *)
let made_nothing_of (w : W.t) served =
  expect_generations_count w 0;
  Check.equal "its uploads" (`Int 0) (`Int (List.length (uploads w)));
  expect_sequence served
    [ "emit job:claim"; "emit job:settle"; "emit job:claim" ]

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
  let failure, error = failure_of (settled ~outcome:"failed" served job) in
  says "its error" error "text/html";
  (* No attempt changes what the service generates: none is spent on it
     again. *)
  Check.equal "its failure" (failed ~failure_class:"deterministic" job) failure;
  made_nothing_of w served

(* The gateway refuses the upload with [status], in the Archivist's words. *)
let upload_refused (status, failure_class, words) (w : W.t) =
  let job = markdown_job w in
  Ollama.script w.ollama [ answer "It was never built." ];
  let mode = w.own.world.archivist.mode in
  mode.refuse_uploads <- Some (status, words);
  Fun.protect ~finally:(fun () -> mode.refuse_uploads <- None) @@ fun () ->
  let served = W.start w in
  let failure, error = failure_of (settled ~outcome:"failed" served job) in
  Check.equal "its failure" (failed ~failure_class job) failure;
  says "its error" error words;
  expect_commits_count w 0

let no_object body (w : W.t) =
  let job = markdown_job w in
  Ollama.script w.ollama [ Ollama.Body body ];
  let served = W.start w in
  let failure, error = failure_of (settled ~outcome:"failed" served job) in
  expect_generations w.ollama [ generation model "yield-markdown" ];
  Check.equal "its failure" (failed job) failure;
  says "its error" error
    (Support.error "unreadable"
       [ ("detail", detail "not-an-object" []); ("stopReason", "unknown") ]);
  Check.equal "its uploads" (`Int 0) (`Int (List.length (uploads w)))

let over_the_window (w : W.t) =
  (* The prompt kept as yield-markdown is 394 tokens, and the job asks for
     300 more: 694, one over this window. *)
  w.ollama.show <- Ollama.Context 693;
  let job = markdown_job w in
  let served = W.start w in
  let failure, error = failure_of (settled ~outcome:"failed" served job) in
  Check.equal "its failure" (failed ~failure_class:"deterministic" job) failure;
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
            less its citation marks, and cites its sources on it"
           end_to_end;
         case
           "says again where it stands as often as the timing table states, \
            while its model writes"
           says_it_still_writes;
         case
           "says again where it stands as often as the timing table states, \
            while its commit waits for the record"
           says_it_waits_for_the_record;
         case
           "cites the passage of each annotation its model cites, read once, \
            and the resource alone where there is no passage to be had"
           cites_passages;
         case
           "says which annotation asked for what it made, as it uploads it, \
            and says when the model was cut off"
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
  (* The gateway refuses the upload of each of these jobs. *)
  @ in_world ~allow_refused:true implementations "yield-refused"
      ~category:[ "a yield job" ]
      (List.map
         (fun ((status, failure_class, _) as refusal) ->
           case
             (Printf.sprintf
                "fails as %s, with the gateway's words, when its upload is \
                 refused with %d"
                failure_class status)
             (upload_refused refusal))
         [
           (* Another file is at the place the job names, and stays there. *)
           (409, "deterministic", "Something else is stored at that place");
           (500, "transient", "The record could not be written");
         ])
