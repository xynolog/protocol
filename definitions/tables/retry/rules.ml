open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Retry_rules

let v =
  Author.table "retry" "rules" ~stamp
    {
      comment =
        "What each retry rule retries, as sets: \
         definitions/tables/retry/cases.ml's rows are examples of them, and \
         its `$comment` says what each rule is for. `boot` and `job` are asked \
         only about a status, and retry one of `statuses` or, for `job`, one \
         at or above `statusFrom`. `transport` retries one of `statuses` when \
         the request carries an `Idempotency-Key` or its method is one of \
         `idempotentMethods`, and nothing with no status: a request whose \
         connection failed is the transport's to send again, not this rule's \
         (contract/TRANSPORT-CONTRACT.md). A session's ask of who its token \
         is, which `validate` makes, is no request this rule is asked about: \
         it is sent again only for want of an answer, and never after a \
         status, 503 among them (contract/TRANSPORT-CONTRACT.md § Failures; \
         definitions/tables/session/cases.ml, `startup`). `refresh` retries \
         one of `statuses`, one at or above `statusFrom`, and, as `noResponse` \
         says, an exchange the issuer did not answer. `follow` is asked only \
         about the code a request failed with, by whoever sends that request \
         again itself. When the code is one of `codes`, a job's follower asks \
         for the job's status again, a jobs unit lists the jobs again, and a \
         worker says who works here, claims and ends a job again, each after \
         `jobAskAgainMs`. A held job sends a batch of annotations again \
         (contract/WORKER-CONTRACT.md A5, which also sends one again, once, \
         after `error`). No rule retries 401: a refused credential is renewed \
         before any rule is asked.";
      boot = { statuses = [ 429; 503; 504 ] };
      job = { statuses = [ 408; 409; 429 ]; status_from = 500 };
      transport =
        {
          statuses = [ 408; 413; 429; 500; 502; 503; 504 ];
          idempotent_methods =
            [ "GET"; "HEAD"; "PUT"; "DELETE"; "OPTIONS"; "TRACE" ];
        };
      refresh =
        { statuses = [ 408; 429 ]; status_from = 500; no_response = true };
      follow =
        {
          codes =
            [
              "bus.timeout";
              "bus.peer-unavailable";
              "rate-limited";
              "unavailable";
            ];
        };
    }
