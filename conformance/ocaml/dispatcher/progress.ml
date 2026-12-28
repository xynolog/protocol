(* Progress and checkpoints (JOBS.md § job:report-progress, § job:checkpoint,
   § Checkpoints): what the holder of a job says of the attempt they hold, while
   it is open. Neither has a reply. *)

open Xynolog_conformance
open Support
open Case

(* A cursor [next] units in, of a unit of [size]. *)
let cursor_at ?(size = 10) next =
  `Assoc
    [
      ("next", `Int next);
      ("size", `Int size);
      ("found", `Int (next * 2));
      ("emitted", `Int next);
      ("errors", `Int (next mod 2));
    ]

(* The job, written once more than [job] was. *)
let written_after reader job =
  D.until reader (D.id_of job) "the job to be written once more"
    (revision_is (revision_of job + 1))

(* ── job:report-progress ──────────────────────────────────────────── *)

let whole w =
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
  let progress =
    `Assoc
      [
        ("percentage", `Int 40);
        ("message", `Assoc [ ("code", str "analyzing-tags") ]);
        ("current", `Assoc [ ("kind", str "category"); ("value", str "Issue") ]);
        ("processed", `Int 1);
        ("total", `Int 2);
      ]
  in
  D.report_progress r.held progress;
  let job = written_after r.creator r.held.job in
  is_job "the job" "running" job;
  Check.equal "its progress" progress (Check.at job [ "progress" ]);
  Check.that "its holder was heard of since they took it"
    (Ptime.is_later (moment job [ "heardAt" ])
       ~than:(moment r.held.job [ "heardAt" ]));
  Check.equal "when they took it"
    (Check.at r.held.job [ "startedAt" ])
    (Check.at job [ "startedAt" ])

let replaces_the_last w =
  let r = D.running w in
  D.report_progress r.held
    (`Assoc
       [ ("percentage", `Int 10); ("processed", `Int 1); ("total", `Int 9) ]);
  let job = written_after r.creator r.held.job in
  D.report_progress r.held (D.percentage 70);
  Check.equal "the job's progress, the later whole" (D.percentage 70)
    (Check.at (written_after r.creator job) [ "progress" ])

(* The job keeps the last report it had room for, through its end. *)
let no_room w =
  let r = D.running w in
  D.report_progress r.held (D.percentage 10);
  let job = written_after r.creator r.held.job in
  D.report_progress r.held
    (`Assoc
       [
         ("percentage", `Int 20);
         ( "current",
           `Assoc [ ("kind", str "category"); ("value", str (no_room_for ())) ]
         );
       ]);
  unchanged w r.creator job;
  Check.equal "the job's progress, once it has ended" (D.percentage 10)
    (Check.at (D.complete r.held) [ "progress" ])

(* What [says] says of a job, by the holder of an attempt and for one, counts
   where they hold that attempt and it is open, and nowhere else. *)
let of_the_open_attempt_alone (says : ?by:D.client -> D.held -> unit) w =
  let r = D.running w in
  let another = D.worker w "another" in
  says ~by:another r.held;
  says ~by:r.creator r.held;
  unchanged w r.creator r.held.job;
  ignore (D.release r.held : Yojson.Safe.t);
  let back = D.status_of r.creator r.held.id in
  says r.held;
  unchanged w r.creator back;
  let second = D.taken ~last_attempt:1 r.held.holder r.held.id in
  says r.held;
  says { second with attempt = 3 };
  unchanged w r.creator second.job;
  says second;
  let ended = D.complete second in
  says second;
  unchanged w r.creator ended

(* ── job:checkpoint ───────────────────────────────────────────────── *)

(* A linking job in a worker's hands. *)
let linked w = D.running ~job:linking w

(* What the job says once [stated] was: each of a unit's cursors, and the units
   finished, in the checkpoints it is made of. *)
let after (r : D.running) stated =
  List.fold_left
    (fun job (unit_cursors, completed_units) ->
      D.checkpoint ?unit_cursors r.held completed_units;
      written_after r.creator job)
    r.held.job stated

let finished job =
  sorted
    (Option.value ~default:(`List [])
       (Protocol.at job [ "metadata"; "completedUnits" ]))

let cursors job = Protocol.at job [ "metadata"; "unitCursors" ]

let finished_units w =
  let r = linked w in
  let job = after r [ (None, [ "Person" ]) ] in
  Check.equal "the units that are finished" (units [ "Person" ]) (finished job);
  member_is "the cursors, of which none was stated" None (cursors job);
  Check.that "its holder was heard of since they took it"
    (Ptime.is_later (moment job [ "heardAt" ])
       ~than:(moment r.held.job [ "heardAt" ]))

let unions w =
  let job =
    after (linked w) [ (None, [ "Person" ]); (None, [ "Place"; "Person" ]) ]
  in
  Check.equal "the units that are finished"
    (units [ "Person"; "Place" ])
    (finished job)

let cursor_unfinished w =
  let job = after (linked w) [ (Some [ ("Person", cursor_at 2) ], []) ] in
  member_is "how far each unit got"
    (Some (`Assoc [ ("Person", cursor_at 2) ]))
    (cursors job);
  Check.equal "the units that are finished" (`List []) (finished job)

let advances w =
  let job =
    after (linked w)
      [
        (Some [ ("Person", cursor_at 2) ], []);
        (Some [ ("Person", cursor_at ~size:12 5) ], []);
        (Some [ ("Person", cursor_at ~size:99 3) ], []);
      ]
  in
  member_is "how far the unit got"
    (Some (`Assoc [ ("Person", cursor_at ~size:12 5) ]))
    (cursors job)

let per_unit w =
  let job =
    after (linked w)
      [
        (Some [ ("Person", cursor_at 2) ], []);
        (Some [ ("Place", cursor_at 7) ], []);
      ]
  in
  member_is "how far each unit got"
    (Some (`Assoc [ ("Person", cursor_at 2); ("Place", cursor_at 7) ]))
    (cursors job)

let its_own_units w =
  let job =
    after (linked w)
      [
        ( Some [ ("Event", cursor_at 9); ("Place", cursor_at 7) ],
          [ "Event"; "Person" ] );
      ]
  in
  Check.equal "the units that are finished" (units [ "Person" ]) (finished job);
  member_is "how far each unit got"
    (Some (`Assoc [ ("Place", cursor_at 7) ]))
    (cursors job)

let finished_cursor_merged w =
  let job =
    after (linked w)
      [
        (Some [ ("Person", cursor_at 2); ("Place", cursor_at 4) ], []);
        (None, [ "Person" ]);
        (Some [ ("Person", cursor_at 9) ], []);
        (Some [ ("Person", cursor_at ~size:99 5) ], []);
      ]
  in
  Check.equal "the units that are finished" (units [ "Person" ]) (finished job);
  member_is "how far each unit got"
    (Some (`Assoc [ ("Person", cursor_at 9); ("Place", cursor_at 4) ]))
    (cursors job)

(* Kept through the end of the attempt, for whoever has the job next. *)
let next_holder w =
  let r = linked w in
  let job =
    after r
      [
        (Some [ ("Person", cursor_at 4) ], []);
        (Some [ ("Person", cursor_at 9) ], [ "Person" ]);
        (Some [ ("Place", cursor_at 3) ], [ "Person" ]);
      ]
  in
  ignore (D.fail r.held "interrupted" : Yojson.Safe.t);
  let next = D.claimed (D.worker w "next") [ D.marks "linking" ] in
  Check.equal "the job claimed" (str (D.id_of job)) (str next.id);
  Check.equal "the units that are finished" (units [ "Person" ])
    (finished next.job);
  member_is "how far each unit got"
    (Some (`Assoc [ ("Person", cursor_at 9); ("Place", cursor_at 3) ]))
    (cursors next.job)

let tests implementations =
  with_dispatcher implementations "job:report-progress"
    [
      case
        "has the job say how far its holder is, whole, and when they were last \
         heard of"
        whole;
      case "takes the place of the last, whole" replaces_the_last;
      case "is not recorded where the job has no room for it" no_room;
      case
        "counts from the attempt's holder alone, for the attempt that is open"
        (of_the_open_attempt_alone (fun ?by held ->
             D.report_progress ?by held (D.percentage 90)));
    ]
  @ with_dispatcher implementations "job:checkpoint"
      [
        case
          "has the job say which units are finished, and no cursor where none \
           was stated"
          finished_units;
        case "unions successive checkpoints" unions;
        case
          "records a cursor for a unit without finishing it: a cursor never \
           says a unit is finished"
          cursor_unfinished;
        case
          "advances a cursor, and never moves it back: a late, older cursor \
           leaves the newer one whole"
          advances;
        case "keeps a cursor per unit" per_unit;
        case "is recorded of the job's own units, and of nothing else"
          its_own_units;
        case
          "keeps the cursor of a unit that finishes, and merges a later cursor \
           for it as any other: one further replaces it, one behind does not"
          finished_cursor_merged;
        case "is there for whoever holds the job next" next_holder;
        case
          "counts from the attempt's holder alone, for the attempt that is open"
          (of_the_open_attempt_alone (fun ?by held ->
               D.checkpoint ?by held [ "highlighting" ]));
      ]
