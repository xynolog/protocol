(* What workers are woken with (JOBS.md § job:queued): a pending job's
   description less its input, which is what a claim is matched against. A
   mark job's is every parameter it was created with, and so is that of a yield
   job that yields a text; one that yields a resource has what it is asked to
   make, without the context it is made from. It holds nothing the dispatcher
   adds to the job it keeps. *)

open Xynolog_conformance
open Support
open Case

let woken ?n w job_id = (D.woken ?n w job_id).payload

let mark_params w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let params =
    `Assoc
      [
        motivation "commenting";
        ("instructions", str "what a first reader would ask");
        ("tone", str "explanatory");
        ("density", `Int 4);
        ("language", str "de");
        ("sourceLanguage", str "en");
      ]
  in
  let job_id = D.created ~resource_id creator "mark" params in
  Check.matching "the wake-up"
    [
      ("jobId", str job_id);
      ("jobType", str "mark");
      ("resourceId", str resource_id);
      ("userId", str creator.did);
    ]
    (woken w job_id);
  Check.equal "the wake-up's params" params
    (Check.at (woken w job_id) [ "params" ])

let tagging w =
  let creator = D.person w "creator" in
  let worker = D.worker w "tagger" in
  let params =
    `Assoc
      [
        motivation "tagging";
        ("schemaId", str "irac");
        ("categories", `List [ str "Issue"; str "Rule" ]);
      ]
  in
  let job_id =
    D.created ~resource_id:(D.resource_id ()) creator "mark" params
  in
  Check.equal "the wake-up's params" params
    (Check.at (woken w job_id) [ "params" ]);
  (* The job a claim hands over does carry it. *)
  has "the claimed job"
    (D.claimed worker [ D.marks "tagging" ])
    [ "params"; "schema" ]

let yield_job w =
  let creator = D.person w "creator" in
  let worker = D.worker w "generator" in
  let resource_id = D.resource_id () in
  let asked =
    [
      ("yields", str "resource");
      ("title", str "Ouranos");
      ("storageUri", str "file://generated/ouranos.md");
      ("prompt", str "in one page");
      ("entityTypes", `List [ str "Person" ]);
      ("language", str "en");
      ("maxTokens", `Int 800);
      ("outputMediaType", str "text/markdown");
      ("task", str "summary");
      ("cite", `Bool true);
    ]
  in
  let _, focus = annotation_on resource_id in
  let job_id =
    D.created creator "yield"
      (D.generation
         ~extra:(("context", D.context_of focus) :: asked)
         resource_id)
  in
  let wake_up = woken w job_id in
  Check.matching "the wake-up"
    [
      ("jobId", str job_id);
      ("jobType", str "yield");
      ("resourceId", str resource_id);
      ("userId", str creator.did);
    ]
    wake_up;
  Check.equal "the wake-up's params" (`Assoc asked)
    (Check.at wake_up [ "params" ]);
  (* The job a claim hands over does carry both. *)
  let held = D.claimed worker [ D.yields ] in
  has "the claimed job" held [ "params"; "context" ];
  has "the claimed job" held [ "params"; "annotationId" ]

let text w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let params =
    D.text_of_a_pdf ~extra:[ ("replaces", str (String.make 64 'a')) ] ()
  in
  let job_id = D.created ~resource_id creator "yield" params in
  Check.matching "the wake-up"
    [
      ("jobId", str job_id);
      ("jobType", str "yield");
      ("resourceId", str resource_id);
      ("params", params);
    ]
    (woken w job_id)

let retried w =
  let r =
    D.running
      ~job:
        (D.Mark
           [
             motivation "tagging";
             ("schemaId", str "irac");
             ("categories", `List [ str "Issue" ]);
           ])
      w
  in
  let job_id = r.ref.job_id in
  let first = woken w job_id in
  D.fail r.worker r.ref "the model timed out";
  ignore
    (D.until_status r.creator job_id "the job to be re-queued" "pending"
      : Yojson.Safe.t);
  Check.equal "the second wake-up" first (woken ~n:2 w job_id)

let tests implementations =
  with_dispatcher implementations "job:queued"
    [
      case
        "wakes workers for a mark job with every parameter it was created \
         with, its motivation among them"
        mark_params;
      case
        "wakes workers for a tagging job as it was created, without the schema \
         the dispatcher resolved for whoever takes it"
        tagging;
      case
        "wakes workers for a yield job with what it is asked to make, without \
         its context or the annotation the dispatcher read there"
        yield_job;
      case
        "wakes workers for a job that yields a text with every parameter it \
         was created with"
        text;
      case "wakes workers for a retried job as it did the first time" retried;
    ]
