(* What becomes of what the Steward asked for (STEWARD.md § What it does about
   what is lacking): when it asks for the text of the same bytes again, and when
   it does not. *)

open Xynolog_conformance
open Support
open Case

(* ── By what the log tells ─────────────────────────────────────────── *)

(* A PDF whose log holds [events], each its type, how long ago it was and what
   it says, by the PDF; and which everyone is then told of. *)
let with_log w events =
  let owner = D.person w "owner" in
  let pdf =
    D.recorded w owner ~told:false ~created:(Record_standin.ago (30 * day))
  in
  List.iter
    (fun event ->
      let type_, ago, said = event pdf in
      ignore
        (Record_standin.append pdf type_ ~at:(Record_standin.ago ago) said
          : Yojson.Safe.t))
    events;
  D.tell w (Record_standin.unarchived pdf);
  pdf

(* An event of the rule's job [number] for the PDF's bytes. *)
let of_job number type_ ago said pdf =
  ( type_,
    ago,
    [ ("jobId", str (D.rules_job ~number pdf)); ("jobType", str "yield") ]
    @ said )

(* The PDF's bytes are given to it. *)
let given ago (pdf : Record_standin.resource) =
  ("yield:updated", ago, [ ("contentChecksum", str pdf.display.checksum) ])

let started number ago =
  of_job number "job:started" ago [ ("yields", str "anchored-text") ]

(* The job ended with [word] of the text, or with nothing said of it. *)
let completed ?word number ago =
  of_job number "job:completed" ago
    (match word with
    | Some word -> [ ("result", `Assoc [ ("anchoredText", str word) ]) ]
    | None -> [])

let assigned number ago =
  of_job number "job:assigned" ago
    [
      ("yields", str "anchored-text");
      ("resourceId", str "res-elsewhere");
      ("holder", str "did:web:record.example:agents:reader");
      ("requester", str "did:web:record.example:users:someone");
    ]

let failed ?failure_class number ago =
  of_job number "job:failed" ago
    ([ ("error", str "it broke"); ("willRetry", `Bool false) ]
    @
    match failure_class with
    | Some said -> [ ("failureClass", str said) ]
    | None -> [])

let not_again (what, events) =
  case
    (Printf.sprintf "does not ask again for the text of the same bytes %s" what)
    (fun w -> only w (with_log w events) [])

let given_up =
  let long_ago = 9 * day in
  [
    ( "once a job for it failed for good",
      [ assigned 1 long_ago; failed 1 long_ago ~failure_class:"deterministic" ]
    );
    ( "once the answer to a job for it was withheld",
      [ assigned 1 long_ago; failed 1 long_ago ~failure_class:"withheld" ] );
    ( "once a job for it completed and left none",
      [ assigned 1 long_ago; completed 1 long_ago ] );
    ( "once a job found the file to be another one, and no event has given it \
       these bytes since",
      [
        given (long_ago + 60);
        assigned 1 long_ago;
        started 1 long_ago;
        completed 1 long_ago ~word:"content-unrecorded";
      ] );
    ( "once a job for it was cancelled before a worker had it",
      [
        of_job 1 "job:cancelled" long_ago
          [ ("requester", str "did:web:record.example:users:someone") ];
      ] );
    ( "within a day of a failure for a passing reason",
      [ assigned 1 day; failed 1 (day - 60) ~failure_class:"transient" ] );
    ( "once three have failed for a passing reason",
      List.concat_map
        (fun number ->
          [
            assigned number long_ago;
            failed number long_ago ~failure_class:"transient";
          ])
        [ 1; 2; 3 ] );
  ]

let again (what, events, number) =
  case (Printf.sprintf "asks again, as number %d, %s" number what) (fun w ->
      let pdf = with_log w events in
      ignore (asked ~number w pdf : Yojson.Safe.t);
      only w pdf [ D.rules_job ~number pdf ])

let asked_again =
  [
    ( "a day after a failure for a passing reason",
      [ assigned 1 (2 * day); failed 1 (day + 60) ~failure_class:"transient" ],
      2 );
    ( "a day after a failure of no class",
      [ assigned 1 (2 * day); failed 1 (day + 60) ],
      2 );
    ( "at once where the file was another one when a worker looked, and an \
       event gave it these bytes after the job had started",
      [
        assigned 1 180;
        started 1 170;
        given 160;
        completed 1 150 ~word:"content-unrecorded";
      ],
      2 );
    ( "at once where a worker had a job the queue no longer has",
      [ assigned 1 60 ],
      2 );
    ( "where three jobs were lost so, which were no failures",
      [ assigned 1 180; assigned 2 120; assigned 3 60 ],
      4 );
  ]

(* A log of which a whole read is never answered: the Archivist's reply would be
   larger than the bus carries. *)
let through_a_large_log w =
  let most = Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes" in
  let owner = D.person w "owner" in
  let pdf =
    D.recorded w owner ~told:false ~created:(Record_standin.ago (30 * day))
  in
  let told ago event =
    let type_, ago, said = event ago pdf in
    ignore
      (Record_standin.append pdf type_ ~at:(Record_standin.ago ago) said
        : Yojson.Safe.t)
  in
  told (2 * day) (assigned 1);
  let note = 100_000 in
  for _ = 0 to most / note do
    ignore (Record_standin.annotated pdf note : Yojson.Safe.t)
  done;
  told (day + 60) (failed 1 ~failure_class:"transient");
  D.tell w (Record_standin.unarchived pdf);
  Check.equal "whom the job is for" (str owner.did)
    (Check.at (asked ~number:2 w pdf) [ "metadata"; "userId" ]);
  only w pdf [ D.rules_job ~number:2 pdf ]

(* ── By what the queue has ─────────────────────────────────────────── *)

let ends_as_a_job_does w =
  let pdf = D.recorded w (D.person w "owner") in
  let id = D.rules_job pdf in
  let worker, ref = taken w pdf in
  D.fail worker ref "the engine is busy" ~extra:transient;
  ignore
    (D.until_status worker id "the job to be put back" "pending"
      : Yojson.Safe.t);
  (* Its own retry, and not another ask. *)
  let again = D.claimed worker [ texts ] in
  Check.equal "the job claimed again" (str id) (str (D.id_of again));
  D.fail worker (D.ref_of again) "the engine is busy" ~extra:transient;
  ignore
    (D.until_status (D.person w "reader") id "the job to have failed" "failed"
      : Yojson.Safe.t);
  D.tell w (Record_standin.unarchived pdf);
  only w pdf [ id ]

let cancelled w =
  let pdf = D.recorded w (D.person w "owner") in
  let id = D.rules_job pdf in
  ignore (asked w pdf : Yojson.Safe.t);
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request (D.person w "other") (named id)));
  D.tell w (Record_standin.archived pdf);
  D.tell w (Record_standin.unarchived pdf);
  only w pdf [ id ];
  D.logged w [ "A rule has given up"; id ]

let tests implementations =
  with_steward implementations "what became of a rule's job"
    (List.map not_again given_up
    @ List.map again asked_again
    @ [
        case "finds what became of a job in a log that is larger than a message"
          through_a_large_log;
        case
          "has its job retried as any job, and does not ask again within the \
           day once it has failed"
          ends_as_a_job_does;
        case "does not ask again for what somebody cancelled" cancelled;
      ])
