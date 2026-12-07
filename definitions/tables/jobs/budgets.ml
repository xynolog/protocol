open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_budgets

let v =
  Author.table "jobs" "budgets" ~stamp
    {
      comment =
        "The retry budget of each job type (JOBS.md § The record): the \
         `maxRetries` the dispatcher writes into a new job's record, by its \
         type. One row for each JobType. Whether a failed attempt is retried \
         within the budget is definitions/tables/jobs/retry_cases.ml's.";
      budgets =
        [
          { job_type = Mark; max_retries = 1 };
          { job_type = Yield; max_retries = 0 };
        ];
    }
