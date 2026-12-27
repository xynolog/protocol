(* A document that does its worst to the process that opens it
   (WORKER-SERVICE.md § A process for each document): a scan that breaks the
   process reading its pixels, keeps it busy without end, or has it answer with
   what is no answer, take all the memory there is, or answer without end; and a
   model's source that takes all the memory there is to compile. Each time that one reading ends, or
   that one compile, and another job the worker holds meanwhile goes on to its
   end.

   What reads the pixels is the stand-in for [tesseract]
   (harness/reader_standin.ml), and the compiler is the service's own. *)

open Xynolog_conformance
open Support
open Case

let detects = List.hd W.ollama_engines
let writes = List.nth W.ollama_engines 1

(* [meanwhile], while the worker has a job under way whose model has been asked
   and has not answered. Then the model answers, and that job is done. It is done
   with the one answer to the one request, whose connection the worker held all
   along: a worker that ended meanwhile, and was started again, let go of it, and
   would have asked anew. *)
let goes_on (w : W.t) served meanwhile =
  let job = highlighting_job w.own "under-way" in
  Ollama.script w.ollama [ Hold ];
  W.announce w.own job;
  Ollama.asked w.ollama 1;
  meanwhile ();
  let asked_for_it () =
    List.filter
      (fun (body, _) -> member "model" body = str detects.model)
      (Dynarray.to_list w.ollama.generations)
  in
  (match asked_for_it () with
  | [ (_, request) ] ->
      Check.that "the worker still waits for the answer it asked for"
        (not request.abandoned)
  | asked ->
      failwith
        (Printf.sprintf
           "the job under way asked its model %d times, and not once"
           (List.length asked)));
  Ollama.release w.ollama (proposing []);
  ignore (settled ~engine:detects served job : Yojson.Safe.t);
  Check.equal "how often its model was asked" (`Int 1)
    (`Int (List.length (asked_for_it ())));
  Check.equal "how often the worker started it" (`Int 1)
    (`Int
       (List.length
          (List.filter (about_job job) (W.emits ~channel:"job:start" served))))

(* What ended [job], once something has: by the channel that said so. *)
let ended ~within served job =
  Client_proxy.until ~timeout:within served.W.proxy ("the end of " ^ job.W.id)
    (fun () ->
      List.find_map
        (fun (e : W.emitted) ->
          if
            about_job job e && e.status <> None
            && List.mem e.channel [ "job:complete"; "job:fail"; "job:cancel" ]
          then Some e.channel
          else None)
        (W.emits served))

(* What a worker may hold at once, in MiB, and what the machine a worker is given
   has: the launcher gives it 2 GiB. *)
let most_held = 2048
let seconds name = float_of_int (Protocol.client_timing name) /. 1000.0

(* What a process has for one page, or for one image. *)
let a_run () = seconds "readerTimeoutMs"

let with_reader (w : W.t) =
  W.start
    ~engines:
      [ W.entry w detects highlighting_only; W.reader [ "application/pdf" ] ]
    ~path:(Reader_standin.directory ^ ":" ^ Sys.getenv "PATH")
    w

(* A worker whose reader of pixels does [does] goes on with its other job. The
   job for the text of [scan] fails within [within] seconds, with [stated] and
   with nothing added; and nothing that a process started is left. [logged] looks
   at what the worker logged of it. *)
let fails_alone does ~within ~scan ~stated ?(logged = fun _ _ -> ()) name
    (w : W.t) =
  Reader_standin.with_one (fun _ -> does) @@ fun _ ->
  let served = with_reader w in
  goes_on w served @@ fun () ->
  let id = "res-ws-bad-" ^ name in
  W.pdf ~bytes:scan w.own id;
  let job = text_job w.own id in
  let began = Run.steady () in
  W.announce w.own job;
  let by = ended ~within:(within +. 15.0) served job in
  let took = Run.steady () -. began in
  (match by with
  | "job:fail" -> ()
  | other ->
      failwith
        (Printf.sprintf "the job ended with %s%s" other
           (match additions w with
           | [ addition ] ->
               ", and what it added is " ^ Check.shown (outcome_of addition)
           | _ -> "")));
  let rest, said = failure_of (settled_text ~channel:"job:fail" served job) in
  Check.equal "its failure" (failed ~will_retry:true job) rest;
  says "its error" said (stated id);
  Check.that
    (Printf.sprintf "it was over in %g seconds: it took %g" within took)
    (took <= within);
  Check.equal "how many texts it added" (`Int 0)
    (`Int (List.length (additions w)));
  logged served job;
  Run.eventually "every process that ran as the reader to be gone" 20.0
    (fun () -> if Reader_standin.running () = [] then Some () else None)

(* The scan has one page, whose process ends twice. *)
let outlives does ~within name w =
  fails_alone does ~within:(within ())
    ~scan:(held_beside (fun beside -> beside.legible_scan))
    ~stated:(fun id ->
      error "reader-ended-again"
        [
          ("job", yield_named "anchored-text");
          ("resourceId", id);
          ("program", Reader_standin.program);
          ("why", "");
        ])
    ~logged:(fun served job ->
      ignore
        (expect_logged served "reader-ended"
           [
             [
               ("program", Reader_standin.program);
               ("jobId", job.id);
               ("resourceId", job.resource_id);
             ];
           ]
          : Yojson.Safe.t list))
    name w

(* A scan of four pages with an image each, which takes all the time an image
   has, twice. It is over in half of what they come to: an image's own limit
   alone would let it have all of that. *)
let pages_without_end = 4
let half_their_time () = float_of_int pages_without_end *. a_run ()

let outlives_every_page w =
  let pages = pages_without_end in
  fails_alone Never_ends ~within:(half_their_time ())
    ~scan:(Pdf.placing ~pages ~times:1 ~width:800 ~height:600 ())
    ~stated:(fun id ->
      error "document-overdue"
        [
          ("job", yield_named "anchored-text");
          ("resourceId", id);
          ("pages", string_of_int pages);
        ])
    "every-page" w

(* One image as large as any that is read, 48000000 pixels, placed forty times on
   one page: 144 MB each time it is decoded, and under 6 GB in all, from a file
   of 100 KB. The worker reads it with a reader of pixels that finds nothing in
   any, and holds one at a time, or a few. *)
let places_one_image_many_times (w : W.t) =
  Reader_standin.with_one (fun _ -> Reads_nothing) @@ fun _ ->
  let served = with_reader w in
  ( goes_on w served @@ fun () ->
    let id = "res-ws-bad-many-times" in
    let bytes = Pdf.placing ~times:40 ~width:8000 ~height:6000 () in
    W.pdf ~bytes w.own id;
    let job = text_job w.own id in
    W.announce w.own job;
    Check.equal "how the job ended" (str "job:complete")
      (str (ended ~within:300.0 served job));
    Check.equal "its completion"
      (completed job
         [
           ("declined", `Bool true);
           ("reason", str "no-text-layer");
           ("contentChecksum", str (Archivist_standin.sha256 bytes));
         ])
      (settled_text served job) );
  let held = Process.most_held served.worker.process in
  Check.that
    (Printf.sprintf "the worker held %d MiB at the most, and no more than %d"
       held most_held)
    (held <= most_held)

(* Two that take all the time there is for an image, and what a slow machine
   needs beside. *)
let for_its_time () = (2.0 *. a_run ()) +. 30.0

(* A process that is stopped for what it takes is so before its time is up:
   one that is stopped by its time alone had taken all it could get by then. *)
let before_its_time () = a_run ()

(* A case that gives its job [within] seconds has these: its job's, and what it
   takes to start a worker beside, and to see that nothing is left. *)
let a_case within = within () +. 120.0

(* 4 GiB, and 1 GiB of answer: no service needs as much for the one image of the
   scan, and each leaves the machine the suite runs on some of its own. *)
let takes_memory = Reader_standin.Takes_memory 4096
let answers_on = Reader_standin.Answers_on 1024

(* A source that takes as much memory: 64 texts of 64 MiB each, all kept. *)
let builds_too_much =
  "#let kept = ()\n\
   #for n in range(64) { kept.push(\"a\" * 67108864) }\n\
   Tea is hot."

let outlives_a_compile (w : W.t) =
  let served =
    W.start
      ~engines:
        [
          W.entry w detects highlighting_only;
          W.entry w writes [ Dispatcher_world.yields ];
        ]
      w
  in
  goes_on w served @@ fun () ->
  let job = Yield_pdf.pdf_job w in
  Ollama.script w.ollama [ answer builds_too_much; answer Yield_pdf.tea ];
  W.announce w.own job;
  Ollama.asked ~timeout:(seconds "pdfCompileTimeoutMs" +. 15.0) w.ollama 3;
  Check.equal "what the model is handed for what the compiler said"
    (str (said "compile-outgrew" []))
    (str (Yield_pdf.asked_to_repair w 2 builds_too_much));
  let completion = settled ~engine:writes served job in
  Check.equal "its completion"
    (generated job (upload_of w) ~truncated:false)
    completion

let tests implementations =
  in_world implementations "bad_document"
    ~category:[ "a document that does its worst" ]
    [
      case "goes on when a scan breaks the process that reads its pixels"
        ~timeout:(a_case for_its_time) ~solo:Reader_standin.alone
        (outlives Crashes ~within:for_its_time "crashes");
      case
        "goes on when a scan keeps the process that reads its pixels for ever"
        ~timeout:(a_case for_its_time) ~solo:Reader_standin.alone
        (outlives Never_ends ~within:for_its_time "never-ends");
      case
        "goes on when each page of a scan takes all its time, and ends it as a \
         whole"
        ~timeout:(a_case half_their_time) ~solo:Reader_standin.alone
        outlives_every_page;
      case
        "goes on when a scan has the process that reads its pixels answer with \
         what is no table"
        ~timeout:(a_case before_its_time) ~solo:Reader_standin.alone
        (outlives Misstates ~within:before_its_time "misstates");
      case
        "goes on when a scan has the process that reads its pixels take memory \
         until it is stopped"
        ~timeout:(a_case before_its_time)
        ~solo:"it may take 4 GiB, which cases beside it would do without"
        (outlives takes_memory ~within:before_its_time "takes-memory");
      case
        "goes on when a scan has the process that reads its pixels answer \
         without end"
        ~timeout:(a_case before_its_time)
        ~solo:"it may answer with 1 GiB, which cases beside it would do without"
        (outlives answers_on ~within:before_its_time "answers-on");
      case
        "goes on when a page places one large image many times over, and does \
         not hold it as often"
        ~timeout:400.0
        ~solo:"it may take 6 GB, which cases beside it would do without"
        places_one_image_many_times;
      case
        "goes on when a model's source takes memory until its compile is \
         stopped, and hands it back"
        ~timeout:180.0
        ~solo:"it may take 4 GiB, which cases beside it would do without"
        outlives_a_compile;
    ]
