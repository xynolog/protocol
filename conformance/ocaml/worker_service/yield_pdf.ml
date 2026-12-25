(* A yield job to PDF (WORKER-SERVICE.md § To PDF): the Typst its model
   writes, compiled, and repaired where the compiler refuses it; the PDF it
   uploads; and the citations it commits on it, each where its claim is on
   the page. The compiler is the service's own, the [typst] its image
   carries. The PDF's anchored text is this file's to give it, once the PDF is
   made: what a Smelter read out of the PDF that [typst] 0.15.1 makes of
   [written], each word and its rectangle measured once and written here to a
   hundredth of a point. *)

open Xynolog_conformance
open Support
open Case

(* ── What the model writes, and where its words land ────────────────── *)

(* A fenced answer (Y3). It cites a claim that ends in the middle of a word
   of the page, "1843."; a source by its name alone, whose parentheses go in
   behind backslashes; a claim that runs over the end of a line; and, of two
   places that read "never built", the second. Its last mark names a resource
   the context never showed. *)
let written =
  "```typst\n\
   = The Analytical Engine\n\n\
   [[res-ws-yield-source: Ada Lovelace published the first program in 1843]]. \
   The engine it was written for was never built. As [[res-ws-yield-source]] \
   tells it, [[res-ws-yield-source: Charles Babbage designed the engine in \
   London, and the program was na\u{00ef}ve by later standards]]. It was \
   [[res-ws-yield-source: never built]]. [[res-ws-not-in-the-context]]\n\
   ```"

(* A line of the page: where its bottom is, its height, and each word of it
   with its left edge and its width. *)
type line = { y : float; height : float; words : (string * float * float) list }

let page =
  [
    {
      y = 761.09;
      height = 15.4;
      words =
        [
          ("The", 70.87, 27.1);
          ("Analytical", 101.82, 72.53);
          ("Engine", 178.2, 48.86);
        ];
    };
    {
      y = 745.6;
      height = 11.;
      words =
        [
          ("Ada", 70.87, 18.1);
          ("Lovelace", 91.71, 39.13);
          ("published", 133.59, 43.62);
          ("the", 179.95, 14.31);
          ("first", 197.01, 18.02);
          ("program", 217.78, 38.57);
          ("in", 259.1, 8.94);
          ("1843.", 270.79, 22.9);
          ("The", 296.44, 17.4);
          ("engine", 316.6, 30.24);
          ("it", 349.58, 6.46);
          ("was", 358.79, 17.53);
          ("written", 379.08, 33.12);
          ("for", 414.95, 13.05);
          ("was", 430.74, 17.53);
          ("never", 451.03, 25.19);
          ("built.", 478.97, 23.04);
          ("As", 504.76, 11.8);
        ];
    };
    {
      y = 731.21;
      height = 11.;
      words =
        [
          ("Notes", 70.87, 25.92);
          ("on", 99.53, 11.51);
          ("the", 113.79, 14.31);
          ("engine", 130.85, 30.24);
          ("(1843)", 163.84, 27.02);
          ("tells", 193.6, 18.49);
          ("it,", 214.85, 8.88);
          ("Charles", 226.47, 34.25);
          ("Babbage", 263.48, 37.79);
          ("designed", 304.01, 39.75);
          ("the", 346.52, 14.31);
          ("engine", 363.58, 30.24);
          ("in", 396.57, 8.94);
          ("London,", 408.26, 36.8);
          ("and", 447.8, 16.54);
          ("the", 467.1, 14.31);
          ("program", 484.16, 38.57);
        ];
    };
    {
      y = 716.83;
      height = 11.;
      words =
        [
          ("was", 70.87, 17.53);
          ("na\u{00ef}ve", 91.15, 24.27);
          ("by", 118.17, 11.09);
          ("later", 132., 20.42);
          ("standards.", 155.17, 45.63);
          ("It", 203.55, 6.74);
          ("was", 213.04, 17.53);
          ("never", 233.33, 25.19);
          ("built.", 261.27, 23.05);
        ];
    };
  ]

(* The page's text: its words parted by a space and its lines by a line end,
   with the space the last mark left and a line end after them. *)
let page_text =
  String.concat "\n"
    (List.map
       (fun line ->
         String.concat " " (List.map (fun (w, _, _) -> w) line.words))
       page)
  ^ " \n"

(* The page's anchored text: [page_text], and each word's place in it and on
   the page [on] says its line is on. *)
let read_of_the_page ?(on = fun _ -> 1) () =
  let at = ref 0 in
  let packed (word, x, width) =
    let start = !at in
    let stop = start + code_points word in
    at := stop + 1;
    `List [ `Float x; `Float width; `Int start; `Int stop ]
  in
  let line_of line =
    `Assoc
      [
        ("p", `Int (on line));
        ("y", `Float line.y);
        ("h", `Float line.height);
        ("words", `List (List.map packed line.words));
      ]
  in
  `Assoc
    [
      ("text", str page_text);
      ("lines", `List (List.map line_of page));
      ("method", str "pdf-text-layer");
      ("pdfClass", str "A");
    ]

type rectangle = { x : float; y : float; width : float; height : float }

(* A claim of [written] where it is on the page: its place in [page_text],
   the PDF's words there, and its rectangle on each line it is on. *)
type claim = { start : int; stop : int; exact : string; on : rectangle list }

let first_program =
  {
    start = 22;
    stop = 70;
    exact = "Ada Lovelace published the first program in 1843";
    (* To the left edge of "1843.", and four fifths of it. *)
    on = [ { x = 70.87; y = 745.6; width = 218.24; height = 11. } ];
  }

let source_name =
  {
    start = 122;
    stop = 148;
    exact = "Notes on the engine (1843)";
    on = [ { x = 70.87; y = 731.21; width = 119.99; height = 11. } ];
  }

let two_lines =
  {
    start = 159;
    stop = 250;
    (* The line's end is the page's, where the source has a space. *)
    exact =
      "Charles Babbage designed the engine in London, and the program\n\
       was na\u{00ef}ve by later standards";
    on =
      [
        { x = 226.47; y = 731.21; width = 296.26; height = 11. };
        (* To the left edge of "standards.", and nine tenths of it. *)
        { x = 70.87; y = 716.83; width = 125.37; height = 11. };
      ];
  }

let never_built =
  {
    start = 259;
    stop = 270;
    exact = "never built";
    (* Five sixths of "built.", of the last line's two words. *)
    on = [ { x = 233.33; y = 716.83; width = 47.15; height = 11. } ];
  }

(* ── The job, and the text of what it makes ─────────────────────────── *)

let pdf_job (w : W.t) = yield_job w.own ~source:case_source (params "yield-pdf")

(* Have [described] run once the job's PDF is made, with the PDF. That is
   before its link from the source is acknowledged, and the job looks for the
   PDF's text after that. *)
let once_made (w : W.t) described =
  let archivist = w.own.world.archivist in
  w.own.hooks <-
    {
      w.own.hooks with
      commit =
        Some
          (fun _ ->
            Dynarray.iter
              (fun (u : Archivist_standin.upload) ->
                if not (Hashtbl.mem w.own.descriptors u.resource_id) then (
                  W.describe_made w.own u;
                  described u.resource_id))
              archivist.uploads;
            None);
    }

(* The PDF has [text] from when it is made. *)
let reads_as (w : W.t) text =
  once_made w (fun id -> ignore (W.give_text w.own id text : Yojson.Safe.t))

(* What a job that has a citation to make asks of the gateway: its upload, its
   link, [reads], what it asks to read the PDF's text, and then what settles
   it. *)
let asked ?(cites = true) reads =
  [ "emit job:claim"; "emit job:start"; "POST /resources"; "emit mark:commit" ]
  @ reads
  @ (if cites then [ "emit mark:commit" ] else [])
  @ [ "emit job:complete"; "emit job:claim" ]

(* The read of [text], which the job's PDF has. *)
let read_once (upload : Archivist_standin.upload) text =
  [ look; W.text_read upload.resource_id text ]

(* The job's reports: its last, [last] times. *)
let reports ?(last = 1) ?(truncated = false) job =
  [
    report job 5 (code "generating-resource");
    report job 95 (code "creating-resource");
  ]
  @ List.init last (fun _ ->
      report job 100
        (code ~members:[ ("truncated", `Bool truncated) ] "complete-generated"))

(* What stands between [before] and [after] in [text], which is nothing else;
   [what] names the text. *)
let between what ~before ~after text =
  Check.that
    (Printf.sprintf "%s is its stated words, and what they are filled with: %s"
       what text)
    (String.length text > String.length before + String.length after
    && String.starts_with ~prefix:before text
    && String.ends_with ~suffix:after text);
  let from = String.length before in
  String.sub text from (String.length text - from - String.length after)

(* Hold that the job failed as [name] states, with no class, after [asks]
   generations, and that nothing was uploaded: the error's words but for
   [fill]. What the compiler said, in their `{said}`, is returned. *)
let fails (w : W.t) served (job : W.job) ~asks name fill =
  let failure, said = failure_of (settled ~channel:"job:fail" served job) in
  Check.equal "its failure" (failed ~will_retry:true job) failure;
  let before, after =
    match
      String.split_on_char '\000' (error name (("said", "\000") :: fill))
    with
    | [ before; after ] -> (before, after)
    | _ -> failwith (name ^ " says what the compiler said once")
  in
  expect_generations_count w asks;
  Check.equal "its uploads" (`Int 0) (`Int (List.length (uploads w)));
  expect_commits_count w 0;
  between (name ^ "'s error") ~before ~after said

(* ── The citations ──────────────────────────────────────────────────── *)

let cited =
  `Assoc
    [
      ("type", str "SpecificResource");
      ("source", str case_source);
      ("purpose", str "linking");
    ]

(* The page and the rectangle a fragment names. *)
let rectangle_of value =
  match
    Scanf.sscanf_opt value "page=%d&viewrect=%f,%f,%f,%f%!"
      (fun page x y width height -> (page, { x; y; width; height }))
  with
  | Some read -> read
  | None -> failwith ("no fragment of a PDF's page: " ^ value)

(* Hold a citation of [claim] on the resource [yielded]: whole, but for its
   rectangles' numbers, and each of those to a twentieth of a point, which is
   what a sum of the measured ones may be out by. *)
let expect_citation yielded claim annotation =
  let fragments, quotes =
    List.partition
      (fun s -> member "type" s = str "FragmentSelector")
      (Check.list annotation [ "target"; "selector" ])
  in
  List.iter
    (fun f ->
      Check.equal "what its fragment conforms to"
        (str "http://tools.ietf.org/rfc/rfc3778")
        (member "conformsTo" f))
    fragments;
  let read =
    List.map (fun f -> rectangle_of (text_of (member "value" f))) fragments
  in
  Check.equal
    (Printf.sprintf "the lines %S is on" claim.exact)
    (`List (List.map (fun _ -> `Int 1) claim.on))
    (`List (List.map (fun (page, _) -> `Int page) read));
  List.iter2
    (fun expected (_, found) ->
      List.iter
        (fun (what, expected, found) ->
          Check.that
            (Printf.sprintf "%S is at %s %g on the page, and not at %g"
               claim.exact what expected found)
            (Float.abs (expected -. found) <= 0.05))
        [
          ("x", expected.x, found.x);
          ("y", expected.y, found.y);
          ("width", expected.width, found.width);
          ("height", expected.height, found.height);
        ])
    claim.on read;
  let target = member "target" annotation in
  Check.equal "its citation, its rectangles apart"
    (`Assoc
       [
         ("@context", str "http://www.w3.org/ns/anno.jsonld");
         ("type", str "Annotation");
         ( "id",
           str
             (annotation_id_of ~body:cited yielded "linking"
                (str
                   (Printf.sprintf "%d:%d:%s" claim.start claim.stop claim.exact)))
         );
         ("motivation", str "linking");
         ( "target",
           `Assoc [ ("type", str "SpecificResource"); ("source", str yielded) ]
         );
         ("body", cited);
         ( "quotes",
           `List
             [
               `Assoc
                 [
                   ("type", str "TextQuoteSelector"); ("exact", str claim.exact);
                 ];
             ] );
       ])
    (match annotation with
    | `Assoc members ->
        `Assoc
          (List.map
             (fun (k, v) ->
               if k = "target" then
                 ( k,
                   `Assoc
                     (List.remove_assoc "selector"
                        (Yojson.Safe.Util.to_assoc target)) )
               else (k, v))
             members
          @ [ ("quotes", `List quotes) ])
    | other -> other)

(* Hold the two batches of a job that cites: its link from the source, and
   the citations of [claims], in that order, on what it made. *)
let expect_cited (w : W.t) served claims =
  let yielded = (upload_of w).resource_id in
  match batches served with
  | `List [ `List [ link ]; `List citations ] ->
      Check.equal "what its link links to"
        (`Assoc
           [
             ("type", str "SpecificResource");
             ("source", str yielded);
             ("purpose", str "linking");
           ])
        (member "body" link);
      Check.equal "how many citations it made"
        (`Int (List.length claims))
        (`Int (List.length citations));
      List.iter2 (expect_citation yielded) claims citations
  | other ->
      failwith ("not a link and a batch of citations: " ^ Check.shown other)

(* ── The cases ──────────────────────────────────────────────────────── *)

(* The instants a PDF says it was made at, each as it writes one. *)
let made_at pdf =
  List.sort_uniq compare (Re.matches (Re.Perl.compile_pat {|D:\d{14}|}) pdf)

let end_to_end (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer written ];
  let text = read_of_the_page () in
  reads_as w text;
  let served = W.start w in
  let completion = settled served job in
  expect_generations w.ollama [ generation model "yield-pdf" ];
  let upload = upload_of w in
  expect_sequence served (asked (read_once upload text));
  Check.that "what it uploaded is a PDF"
    (String.starts_with ~prefix:"%PDF-" upload.file);
  (* 1700000000 seconds after 1970 began. *)
  Check.equal "when its PDF says it was made"
    (strs [ "D:20231114221320" ])
    (strs (made_at upload.file));
  let fields, made_with = fields_of upload [ "instrument" ] in
  Check.equal "its upload's fields"
    (`Assoc
       [
         ("name", str "The Analytical Engine");
         ("format", str "application/pdf");
         ("storageUri", str "file://generated/analytical-engine.pdf");
         ("language", str "en");
         ("sourceResourceId", str case_source);
         ("generationPrompt", str "Write one section.");
         ("jobId", str job.id);
       ])
    fields;
  Check.equal "what its upload says it was made with"
    (`List [ W.instrument job ])
    (`List made_with);
  (* Each claim where the page has it; of the two places that read "never
     built", the one that was cited. *)
  expect_cited w served [ first_program; source_name; two_lines; never_built ];
  expect_progress served job (reports job);
  Check.equal "its completion"
    (generated job upload ~cited:4 ~dropped:1 ~truncated:false)
    completion

(* A source that compiles, and cites nothing. *)
let tea = "= Tea\n\nTea is hot."

let cites_nothing (w : W.t) =
  let first = pdf_job w in
  let second = pdf_job w in
  Ollama.script w.ollama [ answer tea; answer tea ];
  let served = W.start w in
  ignore (settled served first : Yojson.Safe.t);
  ignore (settled served second : Yojson.Safe.t);
  Check.equal "the descriptions it asked for" (`List [])
    (`List (W.payloads served "browse:resource-requested"));
  (* The link from the source of each, and nothing on what was made. *)
  expect_commits_count w 2;
  match uploads w with
  | [ one; other ] ->
      Check.that "one source is one PDF, to the last byte"
        (one.file = other.file)
  | uploads ->
      failwith (Printf.sprintf "it uploaded %d resources" (List.length uploads))

(* A source the compiler refuses: a bracket that is never closed. *)
let broken = "= Tea\n\n[[res-ws-yield-source: Tea is hot]]. #text(red)[It was"

(* [broken] as it is compiled: its mark taken out. *)
let broken_source = "= Tea\n\nTea is hot. #text(red)[It was"

(* Hold that the generation [n] asked for a repair of [source]: the prompt
   definitions/tables/worker/prompt_cases.ml states as yield-pdf-repair, with
   this source and what the compiler said of it in their places. What the
   compiler said is returned. *)
let asked_to_repair (w : W.t) n source =
  let sent =
    text_of (member "prompt" (fst (Dynarray.get w.ollama.generations n)))
  in
  let repair =
    match prompt_case "yield-pdf-repair" with
    | Yield { repair = Some repair; _ } -> repair
    | _ -> failwith "yield-pdf-repair repairs nothing"
  in
  let stated = prompt "yield-pdf-repair" in
  let cut text part =
    match Re.split_delim (Re.compile (Re.str part)) text with
    | [ before; after ] -> (before, after)
    | _ ->
        failwith (Printf.sprintf "%S is not in the prompt once: %s" part text)
  in
  let before, rest = cut stated repair.error in
  let middle, after = cut rest repair.source in
  between
    (Printf.sprintf "the prompt that hands back %S" source)
    ~before
    ~after:(middle ^ source ^ after)
    sent

let repaired (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer broken; answer written ];
  reads_as w (read_of_the_page ());
  let served = W.start w in
  let completion = settled served job in
  expect_generations_count w 2;
  (* The error, and the line of the source it is on. *)
  let said = asked_to_repair w 1 broken_source in
  says "what the compiler said" said "error: ";
  says "what the compiler said" said ":3:";
  (* What was cited in the refused source is cited nowhere. *)
  expect_cited w served [ first_program; source_name; two_lines; never_built ];
  ignore
    (expect_logged served "pdf-repaired" [ [ ("attempt", "1") ] ]
      : Yojson.Safe.t list);
  expect_progress served job (reports job);
  Check.equal "its completion"
    (generated job (upload_of w) ~cited:4 ~dropped:1 ~truncated:false)
    completion

let given_up (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer broken; answer broken; answer broken ];
  let served = W.start w in
  let said = fails w served job ~asks:3 "pdf-uncompiled" [] in
  (* The three sources are one, and the compiler says the same of each but for
     the line that names its file, which is in a directory of its own: what it
     said is handed back whole. *)
  let without_its_file said =
    strs
      (List.filter
         (fun line -> not (Re.execp (Re.compile (Re.str "\u{250c}")) line))
         (String.split_on_char '\n' said))
  in
  List.iter
    (fun n ->
      Check.equal "what the compiler said, as the model is handed it"
        (without_its_file said)
        (without_its_file (asked_to_repair w n broken_source)))
    [ 1; 2 ];
  ignore
    (expect_logged served "pdf-repaired"
       [ [ ("attempt", "1") ]; [ ("attempt", "2") ] ]
      : Yojson.Safe.t list)

(* A source that takes hours to compile: a loop within a loop. *)
let endless =
  "#let n = 0\n\
   #for a in range(100000) { for b in range(100000) { n = n + 1 } }\n\
   Tea is hot."

(* A source that runs past the time a compile has is refused in the stated
   words, and not before that time; and while it runs the service answers
   for its limits, which are no part of the job. *)
let runs_too_long (w : W.t) =
  let bound = Protocol.client_timing "pdfCompileTimeoutMs" / 1000 in
  let job = pdf_job w in
  Ollama.script w.ollama [ Hold; answer tea ];
  let served = W.start w in
  Ollama.asked w.ollama 1;
  (* Its compile begins once the model has answered, and so after this. *)
  let began = Run.steady () in
  Ollama.release w.ollama endless;
  (* Long enough for the answer to be read, and its compile begun. *)
  Run.sleep 2.0;
  ignore (limits_asked w.own : Bus_stream.message);
  expect_generations_count w 1;
  Ollama.asked ~timeout:(float_of_int bound +. 15.0) w.ollama 2;
  let took = Run.steady () -. began in
  Check.that
    (Printf.sprintf "its compile had its %d seconds: it was given %g" bound took)
    (took >= float_of_int bound);
  let completion = settled served job in
  expect_generations_count w 2;
  Check.equal "what the model is handed for what the compiler said"
    (str (said "compile-timed-out" [ ("seconds", string_of_int bound) ]))
    (str (asked_to_repair w 1 endless));
  ignore
    (expect_logged served "pdf-repaired" [ [ ("attempt", "1") ] ]
      : Yojson.Safe.t list);
  Check.equal "its completion"
    (generated job (upload_of w) ~truncated:false)
    completion

(* A source that reads a file outside its directory, and one that names a
   package to be fetched, each refused though the service's environment says
   where files may be read from and what to fetch through. *)
let reaches_nothing (w : W.t) =
  let asked = Dynarray.create () in
  let proxy =
    Serve.start (fun request ->
        Dynarray.add_last asked request.meth;
        Reply { status = 502; headers = []; body = "" })
  in
  Fun.protect ~finally:proxy.stop @@ fun () ->
  let reads = "#read(\"/etc/passwd\")" in
  let fetches = "#import \"@preview/example:0.1.0\": *\n\nTea is hot." in
  let job = pdf_job w in
  Ollama.script w.ollama [ answer reads; answer fetches; answer tea ];
  let served =
    W.start ~unlisted:[ ("TYPST_ROOT", "/"); ("HTTPS_PROXY", proxy.origin) ] w
  in
  let completion = settled served job in
  expect_generations_count w 3;
  List.iteri
    (fun at source ->
      says "what the compiler said"
        (asked_to_repair w (at + 1) source)
        "error: ")
    [ reads; fetches ];
  Check.equal "what was asked of the service's proxy" (`List [])
    (strs (Dynarray.to_list asked));
  Check.equal "its completion"
    (generated job (upload_of w) ~truncated:false)
    completion

(* The cancellation arrives while the model has a source to repair: what it
   answers is not compiled into anything uploaded. *)
let cancelled_at_a_repair (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer broken; Hold ];
  let served = W.start w in
  Ollama.asked w.ollama 2;
  cancel_requested w.own job;
  Ollama.release w.ollama written;
  Check.equal "its cancel" (cancel_of job)
    (settled ~channel:"job:cancel" served job);
  expect_generations_count w 2;
  Check.equal "its uploads" (`Int 0) (`Int (List.length (uploads w)));
  expect_commits_count w 0;
  expect_progress served job [ report job 5 (code "generating-resource") ];
  said_nothing served [ "job:complete"; "job:fail" ]

let cut_off_and_refused (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ cut_off broken ];
  let served = W.start w in
  let said =
    fails w served job ~asks:1 "pdf-cut-off" [ ("maxTokens", "300") ]
  in
  says "what the compiler said" said "error: ";
  ignore (expect_logged served "pdf-repaired" [] : Yojson.Safe.t list)

let cut_off_and_whole (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ cut_off "= Tea\n\nTea is hot, and it" ];
  let served = W.start w in
  let completion = settled served job in
  let upload = upload_of w in
  expect_sequence served (asked ~cites:false []);
  expect_progress served job (reports ~truncated:true job);
  Check.equal "its completion" (generated job upload ~truncated:true) completion

(* What the log says of a PDF whose text is not to be had. *)
let drops_for served (job : W.job) (upload : Archivist_standin.upload) =
  match
    expect_logged served "pdf-text-absent"
      [
        [
          ("jobId", job.id);
          ("resourceId", upload.resource_id);
          ("citations", "4");
        ];
      ]
  with
  | [ line ] -> text_of (member "reason" line)
  | _ -> failwith "it said it once"

(* The job's last report, said for the [count]th time. *)
let last_report served job ~count ~timeout =
  let last = Check.canonical (List.hd (List.rev (reports job))) in
  ignore
    (W.emitted ~count ~timeout
       ~matches:(fun e -> Check.canonical e.payload = last)
       served "job:report-progress"
      : W.emitted)

(* The text is added once the job has said its last report again: it waits,
   and says that it does. *)
let there_later (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer written ];
  once_made w ignore;
  let served = W.start w in
  last_report served job ~count:2
    ~timeout:(20. +. seconds "inferenceHeartbeatMs");
  let upload = upload_of w in
  let text = read_of_the_page () in
  W.add_text w.own upload.resource_id text;
  let completion = settled served job in
  expect_waited served (asked (read_once upload text));
  expect_cited w served [ first_program; source_name; two_lines; never_built ];
  expect_progress served job (reports ~last:2 job);
  Check.equal "its completion"
    (generated job upload ~cited:4 ~dropped:1 ~truncated:false)
    completion

(* Hold that the job completed with its resource and without its citations,
   and that its log says why; what it says is returned. *)
let without_citations (w : W.t) served job completion =
  let upload = upload_of w in
  expect_commits_count w 1;
  Check.equal "its completion"
    (generated job upload ~dropped:5 ~truncated:false)
    completion;
  drops_for served job upload

let never_there (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer written ];
  once_made w ignore;
  let served = W.start w in
  last_report served job ~count:1 ~timeout:20.;
  let reported = Run.steady () in
  let wait = seconds "generatedTextWaitMs" in
  ignore
    (W.emitted ~timeout:(wait +. 20.) ~matches:(about_job job) served
       "job:complete"
      : W.emitted);
  let waited = Run.steady () -. reported in
  Check.that
    (Printf.sprintf "it completed %.1f s after it had made its PDF" waited)
    (waited >= wait -. 0.5);
  let completion = settled served job in
  expect_waited served (asked ~cites:false [ look ]);
  Check.equal "why its log says there is no text" (str "not-yet")
    (str (without_citations w served job completion));
  (* It says its last report again throughout. The one that falls due as the
     wait ends may come or not. *)
  let again = int_of_float (wait /. seconds "inferenceHeartbeatMs") in
  let said = List.length (W.progress served job.id) in
  let first = List.length (reports ~last:0 job) in
  Check.that
    (Printf.sprintf "it said its last report %d times" (said - first))
    (said - first = again || said - first = again + 1);
  expect_progress served job (reports ~last:(said - first) job)

let declined (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer written ];
  let text = `Assoc [ ("declined", str "too-large") ] in
  reads_as w text;
  let served = W.start w in
  let completion = settled served job in
  expect_sequence served (asked ~cites:false (read_once (upload_of w) text));
  Check.equal "why its log says there is no text" (str "too-large")
    (str (without_citations w served job completion));
  expect_progress served job (reports job)

(* The PDF is given other content, an image, as soon as it is made. *)
let replaced (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer written ];
  once_made w (fun id ->
      W.describe
        ~checksum:(Archivist_standin.sha256 "an image")
        w.own id "image/png");
  let served = W.start w in
  let completion = settled served job in
  expect_sequence served (asked ~cites:false [ look ]);
  Check.equal "why its log says there is no text" (str "no-map")
    (str (without_citations w served job completion));
  expect_progress served job (reports job)

(* The description names a text whose file is not there: the read begins again
   from the description once, and then fails. The resource exists, and the job
   completes: it is not the job that failed. *)
let reading_fails (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer written ];
  let text = read_of_the_page () in
  once_made w (fun id ->
      ignore (W.give_text w.own id text : Yojson.Safe.t);
      Hashtbl.remove w.own.world.archivist.beside id);
  let served = W.start w in
  let completion = settled served job in
  let read = read_once (upload_of w) text in
  expect_sequence served (asked ~cites:false (read @ read));
  ignore (without_citations w served job completion : string);
  expect_progress served job (reports job)

(* The page's last line is read on another page than the compiler put it on:
   the claim that ends on it, and the one that is all on it, are at no place
   the compiler says. *)
let elsewhere (w : W.t) =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer written ];
  let last = List.nth page 3 in
  reads_as w
    (read_of_the_page ~on:(fun line -> if line == last then 2 else 1) ());
  let served = W.start w in
  let completion = settled served job in
  let upload = upload_of w in
  expect_cited w served [ first_program; source_name ];
  let dropped =
    [
      ("jobId", job.id);
      ("resourceId", upload.resource_id);
      ("citedResourceId", case_source);
      ("landedPage", "1");
    ]
  in
  let lines = expect_logged served "citation-unfound" [ dropped; dropped ] in
  (* The claim as the source has it, or its first 80 code points. *)
  Check.equal "the claims its log says it dropped"
    (strs
       [
         "Charles Babbage designed the engine in London, and the program was \
          na\u{00ef}ve by late";
         "never built";
       ])
    (`List (List.map (member "exactPreview") lines));
  Check.equal "its completion"
    (generated job upload ~cited:2 ~dropped:3 ~truncated:false)
    completion

(* Hold that a job whose citations were dropped before its upload completes
   with its PDF, and asks for no text. *)
let placed_nothing (w : W.t) source =
  let job = pdf_job w in
  Ollama.script w.ollama [ answer source ];
  let served = W.start w in
  let completion = settled served job in
  let upload = upload_of w in
  Check.that "what it uploaded is a PDF"
    (String.starts_with ~prefix:"%PDF-" upload.file);
  expect_sequence served (asked ~cites:false []);
  Check.equal "its completion"
    (generated job upload ~dropped:1 ~truncated:false)
    completion;
  served

let no_landing (w : W.t) =
  let served =
    placed_nothing w
      "#set page(height: auto)\n[[res-ws-yield-source: Tea is hot]]."
  in
  ignore
    (expect_logged served "citation-unlanded"
       [ [ ("citedResourceId", case_source) ] ]
      : Yojson.Safe.t list)

(* A claim whose end is in the middle of the compiler's own code, where no
   mark can stand. *)
let unmarkable (w : W.t) =
  let served =
    placed_nothing w
      "#set text(size: [[res-ws-yield-source: 12pt]])\nTea is hot."
  in
  ignore
    (expect_logged served "citations-unmarked" [ [ ("citations", "1") ] ]
      : Yojson.Safe.t list)

let tests implementations =
  in_world implementations "yield-pdf" ~category:[ "a yield job to PDF" ]
    ([
       case
         "compiles what its model wrote, uploads the PDF, and cites each claim \
          where it is on the page"
         end_to_end;
       case
         "makes one PDF of one source, to the last byte, and asks for no text \
          of a PDF that cites nothing"
         cites_nothing;
       case
         "hands a source the compiler refuses back to its model, with what the \
          compiler said"
         repaired;
       case "fails, with no class, a job whose second repair is refused too"
         given_up;
       case ~timeout:90.0
         "ends a compile that has run for its time, hands the source back to \
          its model, and goes on with everything else meanwhile"
         runs_too_long;
       case
         "refuses a source that reads a file outside its directory, or that \
          names a package to be fetched"
         reaches_nothing;
       case
         "stops a job that is cancelled while its model repairs a source, and \
          uploads nothing"
         cancelled_at_a_repair;
       case
         "fails, with no class and no repair, a job whose model was cut off in \
          a source the compiler refuses"
         cut_off_and_refused;
       case "keeps a source its model was cut off in that compiles"
         cut_off_and_whole;
       case
         "waits for a text that is not there yet, saying its last report again"
         there_later;
       case
         "completes without its citations a job whose PDF's anchored text says \
          why there is no text"
         declined;
       case
         "completes without its citations a job whose PDF is replaced with an \
          image as soon as it is made"
         replaced;
     ]
    @ [
        case
          "drops a citation whose claim is not where the compiler says it \
           ended, and keeps the others"
          elsewhere;
        case "drops a citation the compiler gives no point for" no_landing;
        case
          "uploads the PDF without marks, and cites nothing, where the marks \
           do not compile"
          unmarkable;
      ])
  @ in_world ~allow_refused:true implementations "yield-pdf-unread"
      ~category:[ "a yield job to PDF" ]
      [
        case
          "completes without its citations a job that cannot read its PDF's \
           text"
          reading_fails;
      ]
  (* It takes the whole of a job's wait, beside the other cases. *)
  @ in_world implementations "yield-pdf-unread-in-time"
      ~category:[ "a yield job to PDF" ]
      [
        case ~timeout:200.0
          "completes without its citations a job whose PDF has no text by the \
           end of its wait, saying its last report again throughout"
          never_there;
      ]
