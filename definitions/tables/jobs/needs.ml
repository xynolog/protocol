open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_needs

let v =
  Author.table "jobs" "needs" ~stamp
    {
      comment =
        "What each kind of job needs of its resource before a worker is handed \
         it (JOBS.md § What a job needs). A need belongs to the kind of job, \
         and no caller states it. The dispatcher keeps a job back until its \
         resource has what it needs, and ends it where that will not come. A \
         need asks for nothing: a rule does \
         (definitions/tables/dispatcher/rules.ml), or a person. One row for \
         `mark` jobs, and one for each thing a `yield` job yields, as \
         definitions/tables/jobs/budgets.ml has them. What becomes of a job by \
         its need, case by case, is \
         definitions/tables/dispatcher/look_cases.ml's.";
      needs =
        [
          { job_type = Mark; yields = None; of_ = [ () ] };
          { job_type = Yield; yields = Some Resource; of_ = [] };
          { job_type = Yield; yields = Some Anchored_text; of_ = [] };
        ];
    }
