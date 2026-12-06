open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_retry_cases

let v =
  Author.table "jobs" "retry-cases" ~stamp
    {
      comment =
        "Whether a failed attempt is retried, as every implementation of the \
         retry predicate must answer it: the dispatcher's queue acts on the \
         answer, and a worker reports it on job:fail as willRetry, so the two \
         must never disagree. A retry is allowed exactly when failureClass is \
         neither \"deterministic\" nor \"withheld\" and retryCount < \
         maxRetries, on the record before the failure is applied \
         (contract/JOBS.md, Retries). Every SDK's `willRetryAfter`, spelled in \
         its own convention, runs every case and fails on any difference; the \
         dispatcher decides with an SDK's, and has none of its own. \
         `failureClass` absent means the failure was not classified. Add a \
         case here before changing an implementation.";
      cases =
        [
          {
            why = "a transient failure with budget left";
            retry_count = 0;
            max_retries = 1;
            failure_class = Some Transient;
            retries = true;
          };
          {
            why = "an unclassified failure is treated as transient";
            retry_count = 0;
            max_retries = 1;
            failure_class = None;
            retries = true;
          };
          {
            why = "the budget is spent";
            retry_count = 1;
            max_retries = 1;
            failure_class = Some Transient;
            retries = false;
          };
          {
            why = "an unclassified failure with the budget spent";
            retry_count = 1;
            max_retries = 1;
            failure_class = None;
            retries = false;
          };
          {
            why =
              "a deterministic failure, whatever budget is left: the same \
               request cannot succeed a second time";
            retry_count = 0;
            max_retries = 3;
            failure_class = Some Deterministic;
            retries = false;
          };
          {
            why =
              "an answer the provider withheld, whatever budget is left: the \
               same request is withheld again";
            retry_count = 0;
            max_retries = 3;
            failure_class = Some Withheld;
            retries = false;
          };
          {
            why =
              "a withheld answer after an earlier retry, with budget still left";
            retry_count = 1;
            max_retries = 3;
            failure_class = Some Withheld;
            retries = false;
          };
          {
            why = "no retries were ever budgeted (a generation job)";
            retry_count = 0;
            max_retries = 0;
            failure_class = Some Transient;
            retries = false;
          };
          {
            why = "budget left after an earlier retry";
            retry_count = 1;
            max_retries = 3;
            failure_class = None;
            retries = true;
          };
        ];
    }
