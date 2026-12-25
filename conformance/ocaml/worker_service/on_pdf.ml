(* A mark job on a PDF (WORKER-SERVICE.md § What a job reads, § Anchoring,
   § Declines): the text is the resource's anchored text, read as an SDK reads
   it, and the worker reads none of the PDF's own bytes; a span is anchored by
   where its text is on the page; a job whose PDF has no text yet waits for
   one; and each end but a text's is a job's own. *)

open Xynolog_conformance
open Support
open Case

(* The PDF's text, and each run of it on the page: two lines of one page. *)
let pdf_text =
  "Ada Lovelace published the first program. Charles Babbage designed the \
   engine."

let line ~y runs =
  `Assoc
    [
      ("p", `Int 1);
      ("y", `Int y);
      ("h", `Int 12);
      ( "words",
        `List
          (List.map
             (fun (x, width, start, stop) ->
               `List [ `Int x; `Int width; `Int start; `Int stop ])
             runs) );
    ]

let lines =
  [
    (* "Ada Lovelace published the first program." and the space after it, on
       the upper line. *)
    line ~y:700 [ (72, 420, 0, 42) ];
    (* "Charles Babbage designed the engine." on the lower. *)
    line ~y:680 [ (72, 360, 42, 78) ];
  ]

let extracted text lines =
  `Assoc
    [
      ("text", str text);
      ("lines", `List lines);
      ("method", str "pdf-text-layer");
    ]

let declined_for reason = `Assoc [ ("declined", str reason) ]

(* A highlighting job on a PDF with no text yet, queued. *)
let pdf_job (w : W.t) name =
  let resource_id = "res-ws-" ^ name in
  W.pdf w.own resource_id;
  W.queued w.own "mark"
    (`Assoc
       [ ("resourceId", str resource_id); ("motivation", str "highlighting") ])

(* A highlighting job on a PDF that has [text], queued. *)
let job_on (w : W.t) name text =
  let job = pdf_job w name in
  ignore (W.give_text w.own job.resource_id text : Yojson.Safe.t);
  job

(* What a job on a PDF asks before it has [text]: the description, for the
   media type; the description again, for the text; the text, by its checksum;
   and never the PDF. *)
let reads (job : W.job) text =
  [
    "emit job:claim";
    "emit job:start";
    look;
    look;
    W.text_read job.resource_id text;
  ]

(* Wait until the worker has been told what the record says of the resource it
   is at, [count] times. *)
let told served count =
  Client_proxy.until ~timeout:20. served.W.proxy
    (Printf.sprintf "description %d" count) (fun () ->
      if List.length (W.carried served "browse:resource-result") >= count then
        Some ()
      else None)

let anchored (w : W.t) =
  let text = extracted pdf_text lines in
  let job = job_on w "pdf" text in
  let resource_id = job.resource_id in
  Ollama.script w.ollama
    [
      proposed
        [ exact "Ada Lovelace"; exact "the first program. Charles Babbage" ];
    ];
  let served = W.start w in
  let completion = settled served job in
  expect_sequence served
    (reads job text
    @ [
        "emit mark:commit";
        "emit job:checkpoint";
        "emit job:complete";
        "emit job:claim";
      ]);
  (* The model is asked about the anchored text. *)
  (match Dynarray.to_list w.ollama.generations with
  | [ (body, _) ] ->
      says "its prompt"
        (text_of (member "prompt" body))
        ("---\n" ^ pdf_text ^ "\n---");
      Check.equal "the format it asked its model for"
        (answer_format "highlighting")
        (member "format" body)
  | generations ->
      failwith
        (Printf.sprintf "it asked its model %d times, not once"
           (List.length generations)));
  let fragment value =
    `Assoc
      [
        ("type", str "FragmentSelector");
        ("conformsTo", str "http://tools.ietf.org/rfc/rfc3778");
        ("value", str value);
      ]
  in
  let annotation id selector =
    `Assoc
      [
        ("@context", str "http://www.w3.org/ns/anno.jsonld");
        ("type", str "Annotation");
        ("id", str id);
        ("motivation", str "highlighting");
        ( "target",
          `Assoc
            [
              ("type", str "SpecificResource");
              ("source", str resource_id);
              ("selector", `List selector);
            ] );
      ]
  in
  Check.equal "what it committed"
    (`List
       [
         `List
           [
             (* Twelve of the upper line's forty-two characters, from its left
                edge: two sevenths of its width. *)
             annotation "QtseQcczJ22XiMGSSc8ub"
               [
                 fragment "page=1&viewrect=72,700,120,12";
                 `Assoc
                   [
                     ("type", str "TextQuoteSelector");
                     ("exact", str "Ada Lovelace");
                     ( "suffix",
                       str
                         " published the first program. Charles Babbage \
                          designed the engine" );
                   ];
               ];
             (* A span over both lines has a rectangle for each, the upper
                first: the end of one, and the start of the other. *)
             annotation "WAvvU5B-Pz7qbEVUMgqe4"
               [
                 fragment "page=1&viewrect=302,700,190,12";
                 fragment "page=1&viewrect=72,680,150,12";
                 `Assoc
                   [
                     ("type", str "TextQuoteSelector");
                     ("exact", str "the first program. Charles Babbage");
                     ("prefix", str "Ada Lovelace published ");
                     ("suffix", str " designed the engine.");
                   ];
               ];
           ];
       ])
    (batches served);
  Check.equal "its completion"
    (completed job [ ("found", `Int 2); ("persisted", `Int 2) ])
    completion

let declined text reason (w : W.t) =
  let job = job_on w "pdf-declined" text in
  let served = W.start w in
  let completion = settled served job in
  Check.equal "its completion"
    (identified job
       [
         ("result", `Assoc [ ("declined", `Bool true); ("reason", str reason) ]);
       ])
    completion;
  expect_sequence served
    (reads job text @ [ "emit job:complete"; "emit job:claim" ]);
  expect_generations_count w 0;
  expect_commits_count w 0

(* What the PDF's bytes were before it was given new content. *)
let earlier = Archivist_standin.sha256 "the PDF as it was"

(* The PDF has the text of what it was, and is given its own once the worker
   has looked and found none. *)
let comes_late (w : W.t) =
  let job = pdf_job w "pdf-late" in
  ignore
    (W.give_text ~read_from:earlier w.own job.resource_id
       (extracted "The text of what it was."
          [ line ~y:700 [ (72, 240, 0, 24) ] ])
      : Yojson.Safe.t);
  Ollama.script w.ollama [ proposed [ exact "Ada Lovelace" ] ];
  let served = W.start w in
  told served 2;
  let text = extracted pdf_text lines in
  W.add_text w.own job.resource_id text;
  let completion = settled served job in
  expect_waited served
    [
      "emit job:claim";
      "emit job:start";
      look;
      W.text_read job.resource_id text;
      "emit mark:commit";
      "emit job:checkpoint";
      "emit job:complete";
      "emit job:claim";
    ];
  Check.equal "its completion"
    (completed job [ ("found", `Int 1); ("persisted", `Int 1) ])
    completion

(* Hold that the job waited for its text and then failed: with no class, so
   that it may be tried again. *)
let never_comes (w : W.t) =
  let job = pdf_job w "pdf-not-yet" in
  let served = W.start w in
  told served 2;
  let looked = Run.steady () in
  let wait = seconds "markTextWaitMs" in
  ignore
    (W.emitted ~timeout:(wait +. 10.) ~matches:(about_job job) served "job:fail"
      : W.emitted);
  let waited = Run.steady () -. looked in
  Check.that
    (Printf.sprintf "it failed %.1f s after it found no text" waited)
    (waited >= wait -. 0.5);
  let failure, said = failure_of (settled ~channel:"job:fail" served job) in
  Check.equal "its failure" (failed ~will_retry:true job) failure;
  says "its error" said
    (error "text-not-yet"
       [ ("job", mark_named "highlighting"); ("resourceId", job.resource_id) ]);
  expect_waited served
    [
      "emit job:claim";
      "emit job:start";
      look;
      "emit job:fail";
      "emit job:claim";
    ];
  expect_generations_count w 0

(* The PDF becomes an image after the worker has read that it is a PDF. *)
let becomes_an_image (w : W.t) =
  let job = pdf_job w "pdf-replaced" in
  w.own.hooks <-
    {
      w.own.hooks with
      described =
        Some
          (fun id ->
            if Dynarray.length w.own.descriptor_reads > 1 then
              W.describe
                ~checksum:(Archivist_standin.sha256 "an image")
                w.own id "image/png");
    };
  let served = W.start w in
  let failure, said = failure_of (settled ~channel:"job:fail" served job) in
  Check.equal "its failure" (failed ~will_retry:true job) failure;
  says "its error" said
    (error "display-changed"
       [ ("job", mark_named "highlighting"); ("resourceId", job.resource_id) ]);
  expect_waited served
    [
      "emit job:claim";
      "emit job:start";
      look;
      "emit job:fail";
      "emit job:claim";
    ];
  expect_generations_count w 0

let tests implementations =
  in_world implementations "pdf" ~category:[ "a job on a PDF" ]
    ([
       case
         "reads the PDF's anchored text and none of its bytes, and anchors \
          each span by its place on the page"
         anchored;
     ]
    @ List.map
        (fun (what, text, reason) ->
          case
            ("completes, declined, a job on a PDF whose anchored text says it \
              is " ^ what)
            (declined text reason))
        [
          ("encrypted", declined_for "encrypted", "encrypted");
          ("corrupt", declined_for "corrupt", "corrupt");
          ("without a text layer", declined_for "no-text-layer", "no-text-layer");
          ("too large", declined_for "too-large", "too-large");
          ("empty", extracted "  \n " [], "empty");
        ]
    @ [
        case
          "waits for the text of a PDF that has only the text of what it was, \
           and goes on when one is added"
          comes_late;
        case
          "fails, with no class, a job on a PDF that has no text by the end of \
           its wait: a later attempt may find one"
          never_comes;
        case
          "fails, with no class, a job on a PDF that is replaced with an image \
           while the job reads it"
          becomes_an_image;
      ])
