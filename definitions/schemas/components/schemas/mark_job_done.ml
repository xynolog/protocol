open Xynolog_protocol_schema

let v =
  Author.component "MarkJobDone"
    (Author.schema
       ~description:
         "What a `mark` job reports when it has done its work, whatever its \
          motivation."
       ~type_:[ Object ]
       ~properties:
         [
           ( "found",
             Author.schema
               ~description:
                 "How many annotations were proposed, before any was checked \
                  against the text."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "persisted",
             Author.schema
               ~description:
                 "What the log holds: the annotations committed, after the \
                  ones that could not be anchored were dropped and repeats \
                  were collapsed."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "errors",
             Author.schema
               ~description:
                 "How many of the proposed could not be anchored in the text. \
                  Absent means none."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "byCategory",
             Author.schema
               ~description:
                 "The annotations persisted per category. A tagging job's; \
                  absent from every other."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~type_:[ Integer ] ~minimum:0.
                    ~maximum:9007199254740991. ())
               () );
           ( "underReportedPieces",
             Author.schema
               ~description:
                 "Total floor-accepted under-reported pieces across the job's \
                  units. Absent means none — the per-unit evidence rides the \
                  terminal progress frame's completedItems; this keeps the \
                  result self-describing without the progress stream."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "uncheckedPieces",
             Author.schema
               ~description:
                 "Pieces whose yield was to be checked against a count and was \
                  not: the count failed, was cut off, or answered no count. \
                  What they found was kept unchecked. Absent means none: every \
                  piece that was to be checked was. A job whose provider \
                  checks no yield has none."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "found"; "persisted" ]
       ~additional_properties:(Boolean_schema false) ())
