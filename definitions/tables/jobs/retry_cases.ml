open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_retry_cases

let v =
  Author.table "jobs" "retry-cases" ~stamp
    {
      comment =
        "Whether a job is tried again after an attempt that failed, as the \
         dispatcher decides it (contract/JOBS.md, Retries): exactly when \
         failureClass is neither \"deterministic\" nor \"withheld\", \
         retryCount < maxRetries, nobody has asked for the job to be stopped, \
         and no resource was made for it, on the record before the failure is \
         applied. Nobody else decides it: whoever wants to know reads it of \
         the job. `failureClass` absent means the failure was not classified. \
         `stopAsked` is stated where the job has a `cancelRequested`, and \
         `resourceMade` where the record has the resource the job makes. The \
         dispatcher runs every case, and fails on a difference.";
      cases =
        [
          {
            why = "a transient failure with budget left";
            retry_count = 0;
            max_retries = 1;
            failure_class = Some Transient;
            stop_asked = None;
            resource_made = None;
            retries = true;
          };
          {
            why = "an unclassified failure is treated as transient";
            retry_count = 0;
            max_retries = 1;
            failure_class = None;
            stop_asked = None;
            resource_made = None;
            retries = true;
          };
          {
            why = "the budget is spent";
            retry_count = 1;
            max_retries = 1;
            failure_class = Some Transient;
            stop_asked = None;
            resource_made = None;
            retries = false;
          };
          {
            why = "an unclassified failure with the budget spent";
            retry_count = 1;
            max_retries = 1;
            failure_class = None;
            stop_asked = None;
            resource_made = None;
            retries = false;
          };
          {
            why =
              "a deterministic failure, whatever budget is left: the same \
               request cannot succeed a second time";
            retry_count = 0;
            max_retries = 3;
            failure_class = Some Deterministic;
            stop_asked = None;
            resource_made = None;
            retries = false;
          };
          {
            why =
              "an answer the provider withheld, whatever budget is left: the \
               same request is withheld again";
            retry_count = 0;
            max_retries = 3;
            failure_class = Some Withheld;
            stop_asked = None;
            resource_made = None;
            retries = false;
          };
          {
            why =
              "a withheld answer after an earlier retry, with budget still left";
            retry_count = 1;
            max_retries = 3;
            failure_class = Some Withheld;
            stop_asked = None;
            resource_made = None;
            retries = false;
          };
          {
            why = "no retries were ever budgeted";
            retry_count = 0;
            max_retries = 0;
            failure_class = Some Transient;
            stop_asked = None;
            resource_made = None;
            retries = false;
          };
          {
            why = "budget left after an earlier retry";
            retry_count = 1;
            max_retries = 3;
            failure_class = None;
            stop_asked = None;
            resource_made = None;
            retries = true;
          };
          {
            why =
              "a transient failure with budget left, of a job somebody asked \
               to stop";
            retry_count = 0;
            max_retries = 1;
            failure_class = Some Transient;
            stop_asked = Some ();
            resource_made = None;
            retries = false;
          };
          {
            why = "an unclassified one of such a job";
            retry_count = 0;
            max_retries = 1;
            failure_class = None;
            stop_asked = Some ();
            resource_made = None;
            retries = false;
          };
          {
            why =
              "a transient failure with budget left, once the resource of the \
               job is made";
            retry_count = 0;
            max_retries = 1;
            failure_class = Some Transient;
            stop_asked = None;
            resource_made = Some ();
            retries = false;
          };
        ];
    }
