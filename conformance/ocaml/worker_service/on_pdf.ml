(* A mark job on a PDF (WORKER-SERVICE.md § What a job reads, § Anchoring,
   § Declines): the text is the resource's anchored text, read as an SDK reads
   it, and the worker reads none of the PDF's own bytes; a span is anchored by
   where its text is on the page; a job whose PDF has no text yet waits for
   somebody who makes it one, or fails; and each end but a text's is a job's
   own. *)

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
let pdf_job ?media_type (w : W.t) name =
  let resource_id = "res-ws-" ^ name in
  W.pdf ?media_type w.own resource_id;
  W.queued w.own "mark"
    (`Assoc
       [ ("resourceId", str resource_id); ("motivation", str "highlighting") ])

(* A highlighting job on a PDF that has [text], queued. *)
let job_on ?media_type (w : W.t) name text =
  let job = pdf_job ?media_type w name in
  ignore (W.give_text w.own job.resource_id text : Yojson.Safe.t);
  job

(* What a job on a PDF asks before it has [text]: the description, for the
   media type; the description again, for the text; the text, by its checksum;
   and never the PDF. *)
let reads (job : W.job) text =
  [ "emit job:claim"; look; look; W.text_read job.resource_id text ]

(* What a job on a PDF asks when the second description names no text it can
   take: [then_], and what ends it. *)
let found_none then_ =
  [ "emit job:claim"; look; look ]
  @ then_
  @ [ "emit job:settle"; "emit job:claim" ]

let asks_the_queue = "emit job:list-requested"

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
        "emit job:settle";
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
  Check.equal "its completion" (completed job [ ("found", `Int 2) ]) completion

let declined ?media_type text reason (w : W.t) =
  let job = job_on ?media_type w "pdf-declined" text in
  let served = W.start w in
  let completion = settled served job in
  Check.equal "its completion"
    (completed job [ ("declined", `Bool true); ("reason", str reason) ])
    completion;
  expect_sequence served
    (reads job text @ [ "emit job:settle"; "emit job:claim" ]);
  expect_generations_count w 0;
  expect_commits_count w 0

(* What the PDF's bytes were before it was given new content. *)
let earlier = Archivist_standin.sha256 "the PDF as it was"

(* A job for the PDF's text that somebody else asked for, which the queue has as
   [status] with [members]. *)
let text_job_beside (w : W.t) (job : W.job) status members =
  W.has_beside w.own
    (`Assoc
       ([
          ("status", str status);
          ( "metadata",
            `Assoc
              [
                ("id", str (Fresh.job_id ()));
                ("type", str "yield");
                ("userId", str (W.did w.own));
                ("created", str "2026-01-01T00:00:00.000Z");
                ("retryCount", `Int 0);
                ("maxRetries", `Int 1);
              ] );
          ( "params",
            `Assoc
              [
                ("resourceId", str job.resource_id);
                ("yields", str "anchored-text");
                ("mediaType", str "application/pdf");
                ("contentChecksum", str (Archivist_standin.sha256 "%PDF-"));
              ] );
        ]
       @ members))

(* What a job says that somebody took. *)
let taken =
  let at = "2026-01-01T00:00:01.000Z" in
  [
    ("attempt", `Int 1);
    ("holder", str "did:web:example.org:users:who-has-it");
    ("startedAt", str at);
    ("progress", `Assoc []);
  ]

let running members =
  taken @ (("heardAt", str "2026-01-01T00:00:01.000Z") :: members)

(* Hold what the job asked of the queue: the jobs of its PDF. *)
let asked_of_the_queue served (job : W.job) =
  match W.payloads served "job:list-requested" with
  | [ asked ] ->
      Check.equal "whose jobs it asked the queue for" (str job.resource_id)
        (member "resourceId" asked)
  | several ->
      failwith
        (Printf.sprintf "it asked the queue %d times, not once"
           (List.length several))

(* Hold that the job was given back once the queue had said that somebody is to
   make its PDF a text: the queue gives it out again when that is over. *)
let waits_for status members (w : W.t) =
  let job = pdf_job w "pdf-text-asked-for" in
  text_job_beside w job status members;
  let served = W.start w in
  Check.equal "its last word" (released job)
    (settled ~outcome:"released" served job);
  asked_of_the_queue served job;
  expect_sequence served (found_none [ asks_the_queue ]);
  expect_generations_count w 0

(* Hold that the job failed, with no class, so that it may be tried again:
   nobody is making its PDF a text that the queue would have it wait for.
   [name] is the error, filled with [fill] beside the job and its resource. *)
let has_none ?(name = "text-not-yet") ?(fill = []) given (w : W.t) =
  let job = pdf_job w "pdf-not-yet" in
  given w job;
  let served = W.start w in
  let failure, said = failure_of (settled ~outcome:"failed" served job) in
  Check.equal "its failure" (failed job) failure;
  says "its error" said
    (error name
       ([ ("job", mark_named "highlighting"); ("resourceId", job.resource_id) ]
       @ fill));
  asked_of_the_queue served job;
  expect_sequence served (found_none [ asks_the_queue; look ]);
  expect_generations_count w 0

(* A person has the job for the text, whom nobody waits for. *)
let made_by_hand (w : W.t) job = text_job_beside w job "running" (running [])
let why = "The file ends in the middle of an object"

(* The job for the text failed, after one that was done: what counts is the
   last. *)
let could_not_be_made (w : W.t) job =
  let ended at = ("completedAt", str at) in
  text_job_beside w job "complete"
    (taken
    @ [
        ended "2026-01-01T00:00:02.000Z";
        ("result", `Assoc [ ("anchoredText", str "content-unrecorded") ]);
      ]);
  text_job_beside w job "failed"
    (taken @ [ ended "2026-01-01T00:00:03.000Z"; ("error", str why) ])

(* The text is added while the job asks the queue who is to make it. *)
let made_meanwhile (w : W.t) =
  let text =
    extracted "The text that came." [ line ~y:700 [ (72, 240, 0, 19) ] ]
  in
  let job = pdf_job w "pdf-text-came" in
  w.own.hooks <-
    {
      w.own.hooks with
      listed =
        Some
          (fun () ->
            ignore (W.give_text w.own job.resource_id text : Yojson.Safe.t));
    };
  Ollama.script w.ollama [ answer "[]" ];
  let served = W.start w in
  Check.equal "its completion"
    (completed job [ ("found", `Int 0) ])
    (settled served job);
  expect_sequence served
    [
      "emit job:claim";
      look;
      look;
      asks_the_queue;
      look;
      W.text_read job.resource_id text;
      "emit job:checkpoint";
      "emit job:settle";
      "emit job:claim";
    ]

(* The PDF is described with a text of other content, as the Archivist describes
   none: a reader passes it over all the same. *)
let text_of_what_it_was (w : W.t) (job : W.job) =
  ignore
    (W.give_text ~read_from:earlier w.own job.resource_id
       (extracted "The text of what it was."
          [ line ~y:700 [ (72, 240, 0, 24) ] ])
      : Yojson.Safe.t)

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
  let failure, said = failure_of (settled ~outcome:"failed" served job) in
  Check.equal "its failure" (failed job) failure;
  says "its error" said
    (error "display-changed"
       [ ("job", mark_named "highlighting"); ("resourceId", job.resource_id) ]);
  expect_sequence served (found_none []);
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
          "reads the anchored text of a PDF whose media type is recorded with \
           a parameter, and in capitals"
          (declined ~media_type:stated_pdf (declined_for "corrupt") "corrupt");
        case
          "fails, with no class, a job on a PDF that has no text and that \
           nobody is asked to give one: a later attempt may find one"
          (has_none (fun _ _ -> ()));
        case
          "gives back a job on a PDF whose text somebody has asked for and \
           nobody has taken"
          (waits_for "pending" []);
        case "gives back a job on a PDF whose text a worker is making"
          (waits_for "running" (running [ ("worker", str "reads-files") ]));
        case
          "does not wait for a text that somebody makes by hand, and fails, \
           with no class"
          (has_none made_by_hand);
        case
          "fails, with no class, a job on a PDF whose text could not be made, \
           and says why"
          (has_none ~name:"text-not-made"
             ~fill:[ ("why", why) ]
             could_not_be_made);
        case "goes on where the text was added while it asked the queue"
          made_meanwhile;
        case
          "fails so too a job on a PDF that is described with the text of what \
           it was, and no other"
          (has_none text_of_what_it_was);
        case
          "fails, with no class, a job on a PDF that is replaced with an image \
           while the job reads it"
          becomes_an_image;
      ])
