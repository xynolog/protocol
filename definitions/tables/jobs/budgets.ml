open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_budgets

let v =
  Author.table "jobs" "budgets" ~stamp
    {
      comment =
        "The retry budget of each kind of job (JOBS.md § The record): the \
         `maxRetries` the dispatcher writes into a new job's record. One row \
         for `mark` jobs, and one for each thing a `yield` job yields \
         (JobYield). Whether a failed attempt is retried within the budget is \
         definitions/tables/jobs/retry_cases.ml's.";
      budgets =
        [
          { job_type = Mark; yields = None; max_retries = 1 };
          { job_type = Yield; yields = Some Resource; max_retries = 0 };
          { job_type = Yield; yields = Some Anchored_text; max_retries = 1 };
        ];
    }
