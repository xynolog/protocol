open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_failure_class_cases

let v =
  Author.table "worker" "failure-class-cases" ~stamp
    {
      comment =
        "How a worker classifies a job's failure, as every worker must \
         classify it: the class it states, as failureClass, where it ends a \
         job as failed, which the retry rule of \
         definitions/tables/jobs/retry_cases.ml then acts on. A `failure` is \
         described as data: its `name`, where it is one of the failures the \
         worker and its inference drivers declare; `aborted`, where the call \
         was torn down by the one who made it; the HTTP `status` it carries; \
         and the `stopReason` of the reply that could not be read: whichever \
         of those it has. A failure that is a string or null is something \
         thrown that is no failure object at all. `failureClass` is what the \
         worker reports: \"deterministic\" (the same request cannot succeed a \
         second time), \"withheld\" (the provider had the request and withheld \
         its answer, and withholds the same request again), \"transient\" \
         (nothing about the request was judged), or null where the failure is \
         not classified and the field is left off the wire, which the retry \
         rule treats as retryable. A deterministic failure and a withheld one \
         are not retried, whatever retry budget is left. Only a failure known \
         to be deterministic or withheld is called so: calling a transient \
         failure either one halves reliability, where the reverse costs one \
         wasted attempt. The rule is asked in this order and the first part \
         that answers decides. (1) What the worker itself raised: a \
         DeterministicJobError, or any kind of one (a YieldCollapseError is \
         one), is deterministic; an InferenceTimeoutError, the worker's own \
         bound on a model call, is transient. (2) What an inference driver \
         raised of a generation, beside a status: a \
         StructuredUnsupportedError, a structured generation asked of a model \
         not known to hold a reply to a schema, which the driver refuses with \
         no request made, is deterministic; an OverWindowError, a generation \
         whose prompt and length are together over its model's window, refused \
         with nothing asked (WORKER-SERVICE.md Y2), is deterministic; a \
         StructuredReadError, a reply it could not read as the array asked \
         for, is deterministic when its stop reason is max_tokens, and with \
         any other stop reason is left unclassified; a ProviderWithheldError, \
         an answer the provider withheld (a refusal, a content filter), is \
         withheld. (3) An abort is transient. An abort is what the language \
         raises when a call is torn down by the one who made it: JavaScript's \
         AbortError, Python's asyncio.CancelledError. A driver reports its \
         library's abort as the language's, and declares none of its own. (4) \
         By status, where the failure carries one as a number: a driver's \
         ProviderStatusError carries the status its provider refused a request \
         with, a generation or what learns a model's limits, and the SDK's \
         failure carries the status a gateway refused with. A status the `job` \
         rule of definitions/tables/retry/rules.ml retries is transient, any \
         other status of 400 or more is deterministic, and a status below 400 \
         decides nothing. (5) Anything else is not classified: a connection \
         that ended or a network failure, whatever the library that reported \
         it calls it, and an answer about a model's limits that does not state \
         them. No part of the rule reads the name a provider's library gives a \
         failure: a driver turns what its library raised into the failures \
         above, or passes it on unread. To run a case a runner builds the \
         failure described: for a `name`, the worker's or the driver's own \
         failure of that name, and a runner refuses a name it does not have; \
         for `aborted`, its language's abort; for a description with neither, \
         a plain failure; and it puts the `status` given on whichever it \
         built. Every worker runs every case against its own classifying of a \
         failure, in whatever language it is written, but a case whose failure \
         it cannot raise, as one whose types hold a status as a number cannot \
         raise one whose status is text, and one that finds a generation over \
         its model's window before its driver is asked raises a \
         DeterministicJobError of it and no OverWindowError: its runner states \
         which cases those are, and refuses any other it cannot build. Add a \
         case here before changing an implementation.";
      cases =
        [
          {
            why =
              "the worker's own mark on a failure it knows cannot succeed a \
               second time: a reply cut off despite the derived budget, a \
               media type with nothing to extract, a place for the job's \
               resource where another file is";
            failure =
              Some
                (Object
                   {
                     name = Some "DeterministicJobError";
                     stop_reason = None;
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why =
              "a yield collapse is a kind of DeterministicJobError: it was \
               measured identical across retries, so a retry is spent for \
               nothing";
            failure =
              Some
                (Object
                   {
                     name = Some "YieldCollapseError";
                     stop_reason = None;
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why =
              "the worker's own bound on a model call ran out: a stall says \
               nothing about the request";
            failure =
              Some
                (Object
                   {
                     name = Some "InferenceTimeoutError";
                     stop_reason = None;
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why =
              "a structured generation asked of a model not known to hold a \
               reply to a schema: the driver refuses it with no request made, \
               and no attempt changes what is known of the model";
            failure =
              Some
                (Object
                   {
                     name = Some "StructuredUnsupportedError";
                     stop_reason = None;
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why =
              "a generation whose prompt and length are together over its \
               model's window, refused with nothing asked: the window is as \
               small on every attempt";
            failure =
              Some
                (Object
                   {
                     name = Some "OverWindowError";
                     stop_reason = None;
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why =
              "a reply that could not be read because the output budget cut it \
               off: the same text is cut off the same way";
            failure =
              Some
                (Object
                   {
                     name = Some "StructuredReadError";
                     stop_reason = Some "max_tokens";
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why =
              "a model that finished and still could not be read stays \
               retryable, and unclassified rather than transient: a resumed \
               unit re-cuts the piece at another size, so the next attempt \
               reads different input, which is neither weather nor the same \
               request";
            failure =
              Some
                (Object
                   {
                     name = Some "StructuredReadError";
                     stop_reason = Some "end_turn";
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = None;
          };
          {
            why =
              "an unreadable reply whose stop reason the provider did not \
               state: not provably repeatable, and a server that is really \
               broken deserves its retry budget";
            failure =
              Some
                (Object
                   {
                     name = Some "StructuredReadError";
                     stop_reason = Some "unknown";
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = None;
          };
          {
            why =
              "only max_tokens says the reply was cut off: any other stop \
               reason leaves an unreadable reply unclassified";
            failure =
              Some
                (Object
                   {
                     name = Some "StructuredReadError";
                     stop_reason = Some "stop_sequence";
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = None;
          };
          {
            why =
              "an answer the provider withheld, by a refusal or a filter, is \
               classed as that and not as a failure of the job: the same \
               request is withheld again";
            failure =
              Some
                (Object
                   {
                     name = Some "ProviderWithheldError";
                     stop_reason = None;
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Withheld;
          };
          {
            why =
              "an abort: the worker's own bound or shutdown tore the call \
               down, and nothing was judged";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = Some ();
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why =
              "an abort is asked about before a status: whatever status rides \
               an abort, no server gave it as a verdict";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = Some ();
                     status = Some (Integer 400);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why = "408 is a timeout, which the job rule retries";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 408);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why =
              "409 is a conflict with what something else holds just then, \
               which the job rule retries: by the next attempt it may have let \
               go";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 409);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why = "429 is the provider saying not now";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 429);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why =
              "500 is retried by the job rule: the alternative is discarding \
               paid work";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 500);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why =
              "503 is a promise to recover: a driver's ProviderStatusError \
               carries the status its provider refused with";
            failure =
              Some
                (Object
                   {
                     name = Some "ProviderStatusError";
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 503);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why =
              "every status from 500 up, a provider's own 529 (overloaded) \
               among them";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 529);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Transient;
          };
          {
            why =
              "400 is a rejected request, a provider's as any other: sent \
               again unchanged it is rejected again";
            failure =
              Some
                (Object
                   {
                     name = Some "ProviderStatusError";
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 400);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why = "401 will be refused again";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 401);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why =
              "404: bytes that are not there will not be there on a second \
               identical read";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 404);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why =
              "413 is not weather: a payload too large is too large again, \
               though an HTTP client's own rule would retry it";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 413);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = Some Deterministic;
          };
          {
            why = "a status below 400 refused nothing, and decides nothing";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (Integer 302);
                     salvage = None;
                     verdict = None;
                   });
            failure_class = None;
          };
          {
            why =
              "a status is a number: text that looks like one is not read as \
               one";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = Some (String "503");
                     salvage = None;
                     verdict = None;
                   });
            failure_class = None;
          };
          {
            why =
              "a failure nothing here recognises, a dropped stream or a \
               network failure for one, carries no status: it stays \
               unclassified and so retryable";
            failure =
              Some
                (Object
                   {
                     name = None;
                     stop_reason = None;
                     aborted = None;
                     status = None;
                     salvage = None;
                     verdict = None;
                   });
            failure_class = None;
          };
          {
            why = "what was thrown is text, not a failure object";
            failure = Some (String "a string");
            failure_class = None;
          };
          {
            why = "nothing at all was thrown as the failure";
            failure = None;
            failure_class = None;
          };
        ];
    }
