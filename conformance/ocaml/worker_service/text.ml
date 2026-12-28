(* A job that gives a resource its text (WORKER-SERVICE.md
   § Giving a resource its text): what it reads and what it adds, of a PDF with
   a text layer, of a scan, and of one with no text to read; the three ways it
   ends with nothing added; what the process that reads a scan can get at; how
   it stands to a text that is there, to one that somebody adds while it reads,
   and to other content that the resource is given at any moment; which content
   it says it was about; how it fails; and what it does when it is asked to stop.
   The worker of these cases runs one engine, which reads files, and none with a
   model: a generation asked for would fail the case.

   What each kind of PDF comes to is definitions/tables/worker/extraction_cases.ml,
   which every implementation runs through its own reader. The documents here
   are a few lines of ASCII (harness/pdf.ml), but for the three files that table
   holds beside its cases, and a case looks for whole words of them: never for
   a page's text as a whole, nor for where a space falls between two words, in
   which readers differ. *)

open Xynolog_conformance
open Support
open Case
module Extraction = Xynolog_protocol.Tables.Worker_extraction_cases

(* A PDF of [bytes], with no text, and a job for its text, queued. *)
let job_on ?metadata ?media_type ?language (w : W.t) name bytes =
  let id = "res-ws-text-" ^ name in
  W.pdf ?media_type ?language ~bytes w.own id;
  text_job ?metadata w.own id

let start ?path (w : W.t) =
  W.start ~engines:[ W.reader [ "application/pdf" ] ] ?path w

(* What a job for a text asks of the gateway, in order: the resource's
   description, [then_], and what settles it. *)
let asked then_ =
  [ "emit job:claim"; look ] @ then_ @ [ "emit job:settle"; "emit job:claim" ]

let bytes_of (job : W.job) = "GET /resources/" ^ job.resource_id

(* The reports of a job that read a document of [pages] pages. *)
let read_through job pages =
  report job 10 (code "loading")
  :: List.init pages (fun at ->
      report job (10 + (85 * (at + 1) / pages)) (code "analyzing"))

(* What a result says it is about: the content that is [bytes]. *)
let about bytes = ("contentChecksum", str (Archivist_standin.sha256 bytes))

(* Hold that the job completed with [word], and said which content it is [of_],
   where the record has one. *)
let ends_with word ?of_ job completion =
  Check.equal "its completion"
    (completed job
       (("anchoredText", str word) :: List.map about (Option.to_list of_)))
    completion

(* Hold that the job added nothing, and completed so. *)
let nothing_added (w : W.t) word ?of_ job completion =
  Check.equal "how many texts it added" (`Int 0)
    (`Int (List.length (additions w)));
  ends_with word ?of_ job completion

(* Of [text], the run from [start] to [end_]. Its offsets count code points,
   and these documents are ASCII, where a string's own positions are the
   same. *)
let run text start end_ = String.sub text start (end_ - start)
let mentions word text = Re.execp (Re.compile (Re.word (Re.str word))) text

(* The pages a text has a word on. A word is on a page when a run of the text
   that is placed on that page has the word in it, which is what
   definitions/tables/worker/extraction_cases.ml says of onPage. *)
let pages_of outcome word =
  let text = text_of (member "text" outcome) in
  List.sort_uniq compare
    (List.filter_map
       (fun item ->
         let at name = Yojson.Safe.Util.to_int (member name item) in
         if mentions word (run text (at "start") (at "end")) then
           Some (at "page")
         else None)
       (Check.list outcome [ "items" ]))

(* ── What it reads ──────────────────────────────────────────────────── *)

let birds =
  Pdf.of_pages
    [
      [ "A marten crosses the scree"; "over the tideline" ];
      [ "and a ptarmigan keeps still" ];
      [ "while an osprey circles" ];
    ]

let adds_its_text (w : W.t) =
  let job = job_on w "layer" birds in
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to job.resource_id ]);
  let addition = addition_of w in
  Check.equal "whose text it added" (str job.resource_id)
    (str addition.added_to);
  Check.equal "who added it" (str (W.did w.own)) (str addition.added_by);
  (* No page of it is a scan: no OCR engine read any of it. *)
  Check.equal "how many programs its text was read with" (`Int 1)
    (`Int (expect_added ~read:birds job addition));
  let outcome = outcome_of addition in
  Check.like "the text it added"
    (`Assoc [ ("kind", str "extracted"); ("method", str "pdf-text-layer") ])
    outcome;
  List.iter
    (fun (word, page) ->
      Check.equal ("the pages of " ^ word)
        (`List [ `Int page ])
        (`List (List.map (fun page -> `Int page) (pages_of outcome word))))
    [
      ("marten", 1);
      ("scree", 1);
      ("tideline", 1);
      ("ptarmigan", 2);
      ("osprey", 3);
    ];
  expect_progress served job (read_through job 3);
  said_nothing served [ "job:checkpoint"; "mark:commit" ];
  ends_with "added" ~of_:birds job completion

(* A scan whose pixels are words, with no text of its own, is the table's class
   B, read by OCR: its text says how it was got and how sure the engine was. A
   worker whose engine reads nothing would decline it. *)
let reads_a_scan (w : W.t) =
  let scan = held_beside (fun beside -> beside.legible_scan) in
  let job = job_on w "scan" scan in
  let served = start w in
  let completion = settled_text served job in
  let addition = addition_of w in
  Check.equal "how many programs its text was read with" (`Int 2)
    (`Int (expect_added ~read:scan job addition));
  let outcome = outcome_of addition in
  Check.like "the text it added"
    (`Assoc
       [
         ("kind", str "extracted");
         ("pdfClass", Extraction.encode_pdf_class Extraction.B);
         ("method", Extraction.encode_extraction_method Extraction.Ocr);
       ])
    outcome;
  Check.that "it says how sure the engine was"
    (Protocol.at outcome [ "ocrConfidence" ] <> None);
  Check.that "it has a character that is no white space"
    (String.trim (text_of (member "text" outcome)) <> "");
  ends_with "added" ~of_:scan job completion

(* What the text of [job] says it was read with. *)
let read_with (w : W.t) (job : W.job) =
  match
    List.filter
      (fun (addition : Archivist_standin.addition) ->
        addition.added_to = job.resource_id)
      (additions w)
  with
  | [ addition ] ->
      Yojson.Safe.from_string (List.assoc "instrument" addition.added_fields)
  | additions ->
      failwith
        (Printf.sprintf "it added %d files to %s, not one"
           (List.length additions) job.resource_id)

(* A scan of a resource in German, whose tag says more than that, is read as
   German: its words have letters that a reader of English makes others of. *)
let reads_a_scan_in_german (w : W.t) =
  let scan = held_beside (fun beside -> beside.legible_german_scan) in
  let job = job_on w "german-scan" scan ~language:"de-DE" in
  let served = start w in
  let completion = settled_text served job in
  let addition = addition_of w in
  Check.equal "how many programs its text was read with" (`Int 2)
    (`Int (expect_added ~read:scan job addition));
  let read = text_of (member "text" (outcome_of addition)) in
  List.iter
    (fun word ->
      Check.that
        (Printf.sprintf "%s is in the text it added, which is %S" word read)
        (Re.execp (Re.compile (Re.str word)) read))
    [ "Gr\u{00fc}\u{00df}e"; "K\u{00f6}ln"; "Stra\u{00df}e"; "f\u{00fc}hrt" ];
  ends_with "added" ~of_:scan job completion

(* The version an OCR engine states of a text names the data it read with. What
   opened the two PDFs is the same program. A job names no data: what the two
   say they are done with is the same. *)
let says_which_data_it_read_with (w : W.t) =
  let english =
    job_on w "stamped-english" (held_beside (fun beside -> beside.legible_scan))
  in
  let german =
    job_on w "stamped-german" ~language:"de"
      (held_beside (fun beside -> beside.legible_german_scan))
  in
  let served = start w in
  let first = ref None in
  let the_same what said =
    match !first with
    | None -> first := Some said
    | Some before -> Check.equal (what ^ ", as of the other") before said
  in
  List.iter
    (fun job -> ignore (settled_with the_same served job : Yojson.Safe.t))
    [ english; german ];
  let names instrument =
    `List (List.map (member "name") (Yojson.Safe.Util.to_list instrument))
  in
  let of_english = read_with w english and of_german = read_with w german in
  Check.equal "the programs that read the two" (names of_english)
    (names of_german);
  Check.that
    ("the version of one of them is another for the German text: "
   ^ Check.shown of_german)
    (of_english <> of_german)

(* A scan that takes over the process that reads its pixels: the stand-in for
   [tesseract] (harness/reader_standin.ml) says, as what it read, what it could
   get at of the service, which has a key. This program gets at all of that of a
   process nobody hides, so what the stand-in is kept from is the service's
   doing. The service is there to be named only once it runs, so the job comes
   after that. *)
let keeps_its_reader_to_itself (w : W.t) =
  Reader_standin.with_one (fun _ -> Reads_nothing) @@ fun around ->
  Check.equal "what a process that is kept from nothing gets at"
    (strs Reader_standin.got_by_a_case)
    (strs (around.gets_at ()));
  Check.equal "what it reaches by the network"
    (strs [ "a connection"; "a datagram" ])
    (strs (around.arrived ()));
  let served =
    start ~path:(Reader_standin.directory ^ ":" ^ Sys.getenv "PATH") w
  in
  around.turns_to (Tries (Process.pid served.worker.process));
  let scan = held_beside (fun beside -> beside.legible_scan) in
  let job = job_on w "taken-over" scan in
  W.announce w.own job;
  let completion = settled_text served job in
  let addition = addition_of w in
  ignore (expect_added ~read:scan job addition : int);
  Check.equal "what the process that read the pixels gets at"
    (strs Reader_standin.kept_from_all)
    (strs
       (Reader_standin.said_in (text_of (member "text" (outcome_of addition)))));
  Check.equal "what it reaches by the network" (strs [])
    (strs (around.arrived ()));
  ends_with "added" ~of_:scan job completion

(* Bytes there is no text to be had from, and why: that is added in the text's
   place, and it is the job's result. *)
let declined_as ?language reason bytes (w : W.t) =
  let bytes = bytes () in
  let job = job_on w ("declined-" ^ reason) bytes ?language in
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to job.resource_id ]);
  let addition = addition_of w in
  ignore (expect_added ~read:bytes job addition : int);
  Check.equal "what it added"
    (`Assoc [ ("kind", str "declined"); ("declined", str reason) ])
    (outcome_of addition);
  Check.equal "its completion"
    (completed job
       [ ("declined", `Bool true); ("reason", str reason); about bytes ])
    completion

(* A job tried again reads the file from its first page: there is nothing of
   the attempt before it to go on from. *)
let tried_again (w : W.t) =
  let job =
    job_on w "again" birds
      ~metadata:[ ("retryCount", `Int 1); ("maxRetries", `Int 1) ]
  in
  let served = start w in
  let completion = settled_text served job in
  expect_progress served job (read_through job 3);
  ignore (expect_added ~read:birds job (addition_of w) : int);
  ends_with "added" ~of_:birds job completion

(* ── When there is nothing to add ───────────────────────────────────── *)

let another_media_type (w : W.t) =
  let id = "res-ws-text-markdown" in
  W.resource w.own id text;
  let job = text_job w.own id in
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked []);
  expect_progress served job [];
  nothing_added w "other-media-type" ~of_:text job completion

let no_display (w : W.t) =
  let job = job_on w "no-display" birds in
  let id = job.resource_id in
  Hashtbl.replace w.own.descriptors id
    (`Assoc
       (("representations", `List [])
       :: List.remove_assoc "representations"
            (Yojson.Safe.Util.to_assoc (Hashtbl.find w.own.descriptors id))));
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked []);
  nothing_added w "other-media-type" job completion

let with_parameters (w : W.t) =
  let job = job_on w "parameters" birds ~media_type:stated_pdf in
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to job.resource_id ]);
  ignore (expect_added ~read:birds job (addition_of w) : int);
  ends_with "added" ~of_:birds job completion

(* The text a person read on a page, and typed out. *)
let typed_out words = Yojson.Safe.from_string (Page_anchored_text.saying words)
let typed = typed_out "What a person typed out."
let checksum_of representation = text_of (member "checksum" representation)

let has_a_text (w : W.t) =
  let job = job_on w "there" birds in
  ignore (W.give_text w.own job.resource_id typed : Yojson.Safe.t);
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked []);
  expect_progress served job [];
  nothing_added w "already-there" ~of_:birds job completion

(* The text it was to replace has been replaced since. *)
let has_another_text (w : W.t) =
  let id = "res-ws-text-another" in
  W.pdf ~bytes:birds w.own id;
  let first = checksum_of (W.give_text w.own id typed) in
  ignore (W.give_text w.own id (typed_out "Put right since.") : Yojson.Safe.t);
  let job = text_job ~replaces:first w.own id in
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked []);
  nothing_added w "already-there" ~of_:birds job completion

let replaces_the_one_named (w : W.t) =
  let id = "res-ws-text-named" in
  W.pdf ~bytes:birds w.own id;
  let replaces = checksum_of (W.give_text w.own id typed) in
  let job = text_job ~replaces w.own id in
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to id ]);
  ignore (expect_added ~replaces ~read:birds job (addition_of w) : int);
  ends_with "added" ~of_:birds job completion

let new_content = Pdf.of_pages [ [ "Another page" ] ]

(* The resource was given other content while the job waited: that is what the
   job reads. *)
let replaced_before_it_began (w : W.t) =
  let job = job_on w "replaced" birds in
  let id = job.resource_id in
  W.pdf ~bytes:new_content w.own id;
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to id ]);
  ignore (expect_added ~read:new_content job (addition_of w) : int);
  ends_with "added" ~of_:new_content job completion

(* The text it was to replace is of the content before: what the resource has now
   has none, and there is nothing to replace. *)
let replaced_with_its_text (w : W.t) =
  let id = "res-ws-text-replaced-with-its-text" in
  W.pdf ~bytes:birds w.own id;
  let replaces = checksum_of (W.give_text w.own id typed) in
  let job = text_job ~replaces w.own id in
  W.pdf ~bytes:new_content w.own id;
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to id ]);
  ignore (expect_added ~read:new_content job (addition_of w) : int);
  ends_with "added" ~of_:new_content job completion

(* The file holds other bytes than the record says of it, and no event has
   told of them: new content was saved there, and is not recorded yet. *)
let not_yet_recorded (w : W.t) =
  let job = job_on w "not-recorded" birds in
  Hashtbl.replace w.own.world.archivist.content
    (W.storage_uri job.resource_id)
    new_content;
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; look ]);
  expect_progress served job [ report job 10 (code "loading") ];
  nothing_added w "content-unrecorded" job completion

(* ── While it reads ─────────────────────────────────────────────────── *)

(* Have [first] run when the description of a resource is asked for the first
   time, before it is answered, and [then_] when it is asked for again. *)
let as_it_looks (w : W.t) ~first ~then_ =
  let looks = ref 0 in
  w.own.hooks <-
    {
      w.own.hooks with
      described =
        Some
          (fun _ ->
            incr looks;
            match !looks with 1 -> first () | 2 -> then_ () | _ -> ());
    }

(* The resource [id] is given other content, by [replaced], between the job's look
   at it and its read of the bytes. *)
let replaced_as_it_looked (w : W.t) id replaced =
  let before = Hashtbl.find w.own.descriptors id in
  as_it_looks w
    ~first:(fun () ->
      replaced ();
      Hashtbl.replace w.own.descriptors id before)
    ~then_:replaced

(* The job has the bytes the resource has by then, and goes on with them. *)
let replaced_before_it_read (w : W.t) =
  let job = job_on w "replaced-as-it-looked" birds in
  let id = job.resource_id in
  replaced_as_it_looked w id (fun () -> W.pdf ~bytes:new_content w.own id);
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; look; added_to id ]);
  expect_progress served job (read_through job 1);
  ignore (expect_added ~read:new_content job (addition_of w) : int);
  ends_with "added" ~of_:new_content job completion

let no_longer_a_pdf (w : W.t) =
  let job = job_on w "no-longer-a-pdf" birds in
  let id = job.resource_id in
  replaced_as_it_looked w id (fun () -> W.resource w.own id text);
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; look ]);
  nothing_added w "other-media-type" ~of_:text job completion

(* Somebody adds a text after the job has read what the record says of the
   resource: the gateway refuses the job's, which says all there is to know. *)
let added_meanwhile (w : W.t) =
  let job = job_on w "meanwhile" birds in
  let id = job.resource_id in
  let before = Hashtbl.find w.own.descriptors id in
  as_it_looks w
    ~first:(fun () ->
      ignore (W.give_text w.own id typed : Yojson.Safe.t);
      Hashtbl.replace w.own.descriptors id before)
    ~then_:ignore;
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to id ]);
  nothing_added w "already-there" ~of_:birds job completion

(* The resource is given other content as soon as its bytes were read: the job
   looks at it no more, and adds the text of what it read. *)
let replaced_meanwhile (w : W.t) =
  let job = job_on w "replaced-meanwhile" birds in
  let id = job.resource_id in
  let mode = w.own.world.archivist.mode in
  mode.once_read <- Some (W.pdf ~bytes:new_content w.own);
  Fun.protect ~finally:(fun () -> mode.once_read <- None) @@ fun () ->
  let served = start w in
  let completion = settled_text served job in
  expect_sequence served (asked [ bytes_of job; added_to id ]);
  ignore (expect_added ~read:birds job (addition_of w) : int);
  ends_with "added" ~of_:birds job completion

(* An upload refused so is sent once more (TRANSPORT-CONTRACT.md § Failures).
   *)
let cannot_be_added (w : W.t) =
  let job = job_on w "refused" birds in
  let mode = w.own.world.archivist.mode in
  let words = "No space left on device" in
  mode.refuse_additions <- Some (500, words);
  Fun.protect ~finally:(fun () -> mode.refuse_additions <- None) @@ fun () ->
  let served = start w in
  let rest, error = failure_of (settled_text ~outcome:"failed" served job) in
  expect_sequence served
    (asked [ bytes_of job; added_to job.resource_id; added_to job.resource_id ]);
  Check.equal "its failure" (failed job) rest;
  says "its error" error words

let unknown_resource (w : W.t) =
  let job = text_job w.own "res-ws-text-unknown" in
  let served = start w in
  let rest, error = failure_of (settled_text ~outcome:"failed" served job) in
  expect_sequence served (asked []);
  expect_progress served job [];
  Check.equal "its failure" (failed job) rest;
  says "its error" error "Resource not found"

(* The stop is asked for before the record has said what the resource is, and so
   before a page is read. *)
let asked_to_stop_as_it_looks (w : W.t) =
  let job = job_on w "stopped" birds in
  as_it_looks w ~first:(fun () -> W.ask_to_stop w.own job) ~then_:ignore;
  let served = start w in
  let last_word = settled_text ~outcome:"released" served job in
  Check.equal "its last word" (released job) last_word;
  Check.equal "how many texts it added" (`Int 0)
    (`Int (List.length (additions w)))

let tests implementations =
  in_world implementations "text" ~category:[ "a job for a text" ]
    ([
       case
         "reads a PDF's text layer page by page, and adds it to the resource \
          with each word's page, under its own job"
         adds_its_text;
       case "reads a scan by OCR, and says so and how sure the engine was"
         reads_a_scan;
       case "reads a scan in the language its resource is in"
         reads_a_scan_in_german;
       case "says which language's data it read a scan with"
         says_which_data_it_read_with;
       case ~solo:Reader_standin.alone
         "reads a scan in a process that gets at no key, and can neither end \
          the service nor reach the network"
         keeps_its_reader_to_itself;
       case "adds why there is no text, of a file that is no PDF"
         (declined_as "corrupt" (fun () -> "%PDF- and nothing more"));
       case "adds why there is no text, of an encrypted PDF"
         (declined_as "encrypted" (fun () ->
              held_beside (fun beside -> beside.encrypted)));
       case
         "adds why there is no text, of a scan in a language its OCR engine \
          has no data for"
         (declined_as "language-not-taken" ~language:"qaa" (fun () ->
              held_beside (fun beside -> beside.legible_scan)));
       case "reads from the first page when it is tried again" tried_again;
     ]
    @ [
        case "reads nothing of a resource of another media type than the job's"
          another_media_type;
        case "reads nothing of a resource that has no display" no_display;
        case
          "reads a PDF whose media type is recorded with a parameter, and in \
           capitals"
          with_parameters;
        case "reads nothing of a resource that has a text" has_a_text;
        case
          "reads nothing where the text it was to replace has been replaced \
           since"
          has_another_text;
        case "replaces the text its job names" replaces_the_one_named;
        case "reads the content the resource was given while the job waited"
          replaced_before_it_began;
        case
          "reads that content where the text its job names is of the one before"
          replaced_with_its_text;
        case "reads the content the resource was given as the job looked at it"
          replaced_before_it_read;
        case
          "adds nothing where that content is of another media type than the \
           job's"
          no_longer_a_pdf;
        case
          "adds nothing where the file holds bytes the record does not say it \
           has"
          not_yet_recorded;
        case
          "adds the text of what it read, whatever content the resource has by \
           then"
          replaced_meanwhile;
        case "fails on a resource the record does not have" unknown_resource;
        case "stops when it is asked to, and adds nothing"
          asked_to_stop_as_it_looks;
      ])
  (* The gateway refuses the text of each of these jobs. *)
  @ in_world ~allow_refused:true implementations "text-refused"
      ~category:[ "a job for a text" ]
      [
        case "leaves the text somebody added while it read as it is"
          added_meanwhile;
        case "fails, with the gateway's words, where its text cannot be added"
          cannot_be_added;
      ]
