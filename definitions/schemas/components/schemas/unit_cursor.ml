open Xynolog_protocol_schema

let v =
  Author.component "UnitCursor"
    (Author.schema
       ~description:
         "The furthest a single unit got, and what it had counted when it got \
          there. A unit left partway is resumed from its cursor rather than \
          redone. A finished unit keeps its cursor: `next` at the length of \
          the text, `size` the size its last piece was cut at, and its final \
          `found`, `emitted` and `errors`, so that an attempt that skips the \
          unit still counts it. A cursor never says a unit is finished, \
          wherever it stands: `completedUnits` does. A unit is an entity type \
          for a linking job, a category for a tagging job, and the job's own \
          motivation for every other — which is why a unit-grain checkpoint \
          alone is too coarse: those three have exactly one unit, so nothing \
          could be recorded until the whole document was done.\n\n\
          MERGE IS MONOTONE PER UNIT, not a union. `completedUnits` is a set \
          and converges under concurrent snapshots because a set only grows; a \
          cursor converges only if a stale snapshot can never move it \
          backward.\n\n\
          IT CARRIES THE UNIT'S RUNNING TALLIES TOO, and they are required. A \
          resumed unit counts only the chunks it actually runs, so without \
          them a retry's terminal record reports the remainder of the document \
          as if it were the whole — measured at a `found` of 19 where the \
          document yielded 25. The position and the tallies are ONE \
          observation of the same committed chunk; splitting them would let a \
          resume take the saving and still report a number nobody can trust."
       ~type_:[ Object ]
       ~properties:
         [
           ( "next",
             Author.schema
               ~description:
                 "Unicode code points of the text consumed once the last \
                  COMMITTED chunk completed — the resume position, and the \
                  length of the text for a unit whose last chunk it was. \
                  Deliberately the chunk's `next`, never its `at`: the \
                  checkpoint must not lead the log, so it records where a \
                  chunk that is already durable ended, not where the in-flight \
                  one began. Recording `at` would make a resume re-run the \
                  chunk it already paid for."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "size",
             Author.schema
               ~description:
                 "The token size that last committed chunk was cut at — the \
                  calibration the attempt paid for over the chunks before it. \
                  A resume seeds from this and then takes ONE adaptive step, \
                  as if the last outcome were a failure, which it was: the job \
                  died. Seeding alone would re-cut the failing piece \
                  identically; opening at the default would discard the \
                  calibration."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "found",
             Author.schema
               ~description:
                 "Items detection has returned for this unit through the last \
                  committed chunk — the numerator a resumed attempt continues \
                  from rather than restarting at zero. Counts what was \
                  proposed, before dedupe."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "emitted",
             Author.schema
               ~description:
                 "Annotations actually committed for this unit through the \
                  last committed chunk, after dedupe. With `found` and \
                  `errors` it is what the job's terminal result reports, so a \
                  resumed unit seeds all three and its record describes the \
                  whole document rather than one attempt's share."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "errors",
             Author.schema
               ~description:
                 "Items detection returned for this unit through the last \
                  committed chunk that could not be anchored in the text. \
                  Carried with the other two tallies so that a resumed job \
                  reports the whole document's, and not only its last \
                  attempt's."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "next"; "size"; "found"; "emitted"; "errors" ]
       ())

(* How far a job's holder got, wherever a message says it. *)
let checkpoint =
  [
    ( "completedUnits",
      Author.schema
        ~description:
          "The units whose annotations are all recorded. A later attempt skips \
           them. The queue adds them to those it has."
        ~type_:[ Array ]
        ~items:(Author.schema ~type_:[ String ] ())
        () );
    ( "unitCursors",
      Author.schema
        ~description:
          "The furthest each unit begun got, keyed by unit, with what it had \
           counted there. A unit named in `completedUnits` is stated here too, \
           by the cursor it ended at. A cursor never says a unit is finished; \
           only `completedUnits` does. The queue keeps the furthest of each \
           unit, so one that is said late moves none backward."
        ~type_:[ Object ]
        ~additional_properties:(Author.schema ~ref_:(Author.ref v) ())
        () );
  ]
