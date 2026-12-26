open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Dispatcher_rules

let v =
  Author.table "dispatcher" "rules" ~stamp
    {
      comment =
        "The rules by which the dispatcher asks for jobs itself (JOBS.md § \
         What the dispatcher asks for itself). A rule says what should exist, \
         and which kind of job makes it. The dispatcher compares its rules \
         with the record and the queue, and asks for what is missing. It names \
         no media type: how a resource comes to its text is the `textSource` \
         of its display's type in definitions/tables/media_types/registry.ml. \
         What becomes of a resource by them, case by case, is \
         definitions/tables/dispatcher/look_cases.ml's.";
      rules =
        [
          {
            job = { job_type = Yield; yields = Some Anchored_text };
            failures_count = 3;
            ask_again_ms = 86400000;
            pause_after_count = 3;
          };
        ];
    }
