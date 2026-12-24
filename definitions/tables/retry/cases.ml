open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Retry_cases

let v =
  Author.table "retry" "cases" ~stamp
    {
      comment =
        "Whether a failed request is worth another attempt, as every \
         implementation must answer it. definitions/tables/retry/rules.ml \
         states what each rule retries, as sets; each row here is an example \
         of them, and the compiler holds every row to them. `rules`: the five \
         named rules, each for one context, asked about a response's `status`, \
         the request's `method`, and whether it carries an `Idempotency-Key` \
         (`keyed`), or, by `follow`, the code a request failed with (`code`); \
         a row that omits `status` or `method` leaves it unstated, and one \
         that omits `keyed` states a request with no key. `boot`: a boot pass \
         or a bus request, where the peer is usually seconds from ready. \
         `job`: a job's retry budget, where not retrying discards paid work. \
         `transport`: an HTTP client's request, retried only when a repeat \
         cannot cause a second effect: its method cannot, or it carries an \
         `Idempotency-Key`, whose repeat the server answers as it answered the \
         first. A 401 is not retried by any rule: a refused credential is \
         renewed before any rule is asked (contract/TRANSPORT-CONTRACT.md § A \
         refused credential), and the same token gets the same answer. \
         `refresh`: exchanging a refresh token at its issuer, where the \
         issuer's answer is the verdict and its absence never is. `follow`: \
         what a client that follows jobs asks of the queue, asked about the \
         code it failed with (`code`): a job's follower's ask for the job's \
         status, where asking again is how a follower that heard nothing \
         learns how its job ended, and a failure that asking again cannot mend \
         ends the follower, never the job; and a jobs unit's listing of the \
         open jobs and its asks for a status, which end neither. `retryAfter`: \
         the wait a `Retry-After` header states, in milliseconds, when it \
         gives whole seconds, the form the gateway sends; `ms` is null when it \
         states none. Every SDK runs `retryAfter` and every rule it keeps, and \
         names each rule it does not keep and why. `job` is the worker's: an \
         SDK may leave it out, and every worker runs it. Every SDK follows \
         jobs, so every SDK runs `follow`.";
      rules =
        [
          Boot
            {
              why = "429 is the server saying not now";
              status = 429;
              retries = true;
            };
          Boot
            {
              why = "503 is a promise to recover";
              status = 503;
              retries = true;
            };
          Boot
            {
              why = "504 is a promise to recover";
              status = 504;
              retries = true;
            };
          Boot
            {
              why =
                "500 is an unclassified fault: replaying it inside a boot pass \
                 re-runs whatever broke it";
              status = 500;
              retries = false;
            };
          Boot
            {
              why = "401 means the gateway is up and refused";
              status = 401;
              retries = false;
            };
          Boot
            { why = "400 will be refused again"; status = 400; retries = false };
          Boot
            {
              why =
                "422 is a key used for another request, and will be refused \
                 again";
              status = 422;
              retries = false;
            };
          Job { why = "408 is a timeout"; status = 408; retries = true };
          Job
            {
              why =
                "409 is a conflict with what something else holds just then: \
                 by the next attempt it may have let go";
              status = 409;
              retries = true;
            };
          Job
            {
              why = "429 is the server saying not now";
              status = 429;
              retries = true;
            };
          Job
            {
              why =
                "500 is retried here where boot refuses it: the alternative is \
                 discarding paid work";
              status = 500;
              retries = true;
            };
          Job
            {
              why =
                "502 is a gateway that got no good answer from behind it: the \
                 next attempt may";
              status = 502;
              retries = true;
            };
          Job
            {
              why = "503 is a promise to recover";
              status = 503;
              retries = true;
            };
          Job
            {
              why = "504 is a promise to recover";
              status = 504;
              retries = true;
            };
          Job
            { why = "400 will be refused again"; status = 400; retries = false };
          Job
            { why = "401 will be refused again"; status = 401; retries = false };
          Job
            { why = "404 will be refused again"; status = 404; retries = false };
          Transport
            {
              why =
                "a 401 on a POST is not retried: a refused credential is \
                 renewed, never retried";
              status = Some 401;
              method_ = Some "POST";
              keyed = None;
              retries = false;
            };
          Transport
            {
              why =
                "a 401 on a GET is not retried either: the method makes no \
                 difference to a refused credential";
              status = Some 401;
              method_ = Some "GET";
              keyed = None;
              retries = false;
            };
          Transport
            {
              why = "a 401 with no method stated is not retried";
              status = Some 401;
              method_ = None;
              keyed = None;
              retries = false;
            };
          Transport
            {
              why =
                "a 502 on a POST is not retried: it may already have been \
                 processed, and a repeat writes twice";
              status = Some 502;
              method_ = Some "POST";
              keyed = None;
              retries = false;
            };
          Transport
            {
              why =
                "a 502 on a POST that carries an Idempotency-Key is retried: \
                 whatever the first did, the repeat is answered as it was";
              status = Some 502;
              method_ = Some "POST";
              keyed = Some true;
              retries = true;
            };
          Transport
            {
              why = "a 503 on a keyed POST is retried";
              status = Some 503;
              method_ = Some "POST";
              keyed = Some true;
              retries = true;
            };
          Transport
            {
              why =
                "a 400 on a keyed POST will be refused again: a key makes a \
                 repeat harmless, not a refused request acceptable";
              status = Some 400;
              method_ = Some "POST";
              keyed = Some true;
              retries = false;
            };
          Transport
            {
              why =
                "a 422 on a keyed POST is a key used for another request, and \
                 is refused again";
              status = Some 422;
              method_ = Some "POST";
              keyed = Some true;
              retries = false;
            };
          Transport
            {
              why =
                "a keyed request is retried with no method stated: the key, \
                 not the method, is what makes the repeat harmless";
              status = Some 503;
              method_ = None;
              keyed = Some true;
              retries = true;
            };
          Transport
            {
              why = "a 502 on a GET is retried";
              status = Some 502;
              method_ = Some "GET";
              keyed = None;
              retries = true;
            };
          Transport
            {
              why = "a 504 on a GET is retried";
              status = Some 504;
              method_ = Some "GET";
              keyed = None;
              retries = true;
            };
          Transport
            {
              why = "a 503 on a PUT is retried: PUT is idempotent";
              status = Some 503;
              method_ = Some "PUT";
              keyed = None;
              retries = true;
            };
          Transport
            {
              why = "a 500 on a DELETE is retried: DELETE is idempotent";
              status = Some 500;
              method_ = Some "DELETE";
              keyed = None;
              retries = true;
            };
          Transport
            {
              why = "a 429 on a POST is not retried by this rule";
              status = Some 429;
              method_ = Some "POST";
              keyed = None;
              retries = false;
            };
          Transport
            {
              why = "a 429 on a GET is retried";
              status = Some 429;
              method_ = Some "GET";
              keyed = None;
              retries = true;
            };
          Transport
            {
              why = "a 413 on a GET is retried";
              status = Some 413;
              method_ = Some "GET";
              keyed = None;
              retries = true;
            };
          Transport
            {
              why = "the method is read in any case";
              status = Some 408;
              method_ = Some "get";
              keyed = None;
              retries = true;
            };
          Transport
            {
              why = "a 404 on a GET will be refused again";
              status = Some 404;
              method_ = Some "GET";
              keyed = None;
              retries = false;
            };
          Transport
            {
              why =
                "a 500 with no method stated is not retried: unstated reads as \
                 unsafe";
              status = Some 500;
              method_ = None;
              keyed = None;
              retries = false;
            };
          Transport
            {
              why = "no status is not retried by this rule";
              status = None;
              method_ = Some "GET";
              keyed = None;
              retries = false;
            };
          Refresh
            {
              why =
                "no response at all is the network, not the issuer: the \
                 session survives a lost packet";
              status = None;
              retries = true;
            };
          Refresh
            {
              why =
                "400 is the issuer refusing the grant: terminal on the first \
                 answer";
              status = Some 400;
              retries = false;
            };
          Refresh
            {
              why = "401 is the issuer refusing the client";
              status = Some 401;
              retries = false;
            };
          Refresh
            {
              why =
                "404 on the token endpoint is a misconfiguration, not a \
                 promise to recover: unclassified is terminal";
              status = Some 404;
              retries = false;
            };
          Refresh { why = "408 is not now"; status = Some 408; retries = true };
          Refresh { why = "429 is not now"; status = Some 429; retries = true };
          Refresh
            {
              why =
                "500 is retried here where boot refuses it: one idempotent \
                 exchange has no side effect to replay";
              status = Some 500;
              retries = true;
            };
          Refresh { why = "503 is not now"; status = Some 503; retries = true };
          Follow
            {
              why = "a reply that did not come in time may come to the next ask";
              code = "bus.timeout";
              retries = true;
            };
          Follow
            {
              why =
                "the service that answers is not connected yet: the one bus \
                 failure worth asking again";
              code = "bus.peer-unavailable";
              retries = true;
            };
          Follow
            {
              why = "a limit said not now";
              code = "rate-limited";
              retries = true;
            };
          Follow
            {
              why = "the gateway could not be reached, or answered 5xx";
              code = "unavailable";
              retries = true;
            };
          Follow
            {
              why = "a refusal that states no code is the same at every ask";
              code = "bus.rejected";
              retries = false;
            };
          Follow
            {
              why =
                "the queue has no record of the job, deleted or never there, \
                 and will have none at the next ask";
              code = "bus.not-found";
              retries = false;
            };
          Follow
            {
              why =
                "a page too large to send is as large at the next ask: a \
                 smaller one is another";
              code = "bus.too-large";
              retries = false;
            };
          Follow
            {
              why =
                "the caller may not ask, and will not be able to at the next \
                 ask";
              code = "bus.unauthorized";
              retries = false;
            };
          Follow
            {
              why = "the bus stopped: nothing is left to ask on";
              code = "bus.closed";
              retries = false;
            };
          Follow
            {
              why = "lacking permission is not mended by asking again";
              code = "forbidden";
              retries = false;
            };
          Follow
            {
              why = "a failure no other code names is not known to pass";
              code = "error";
              retries = false;
            };
        ];
      retry_after =
        [
          { why = "whole seconds"; header = Some "5"; ms = Some 5000 };
          {
            why = "zero seconds is a stated wait of none";
            header = Some "0";
            ms = Some 0;
          };
          {
            why = "surrounding whitespace is not part of the value";
            header = Some " 7 ";
            ms = Some 7000;
          };
          { why = "no header states no wait"; header = None; ms = None };
          {
            why = "an empty header states no wait";
            header = Some "";
            ms = None;
          };
          {
            why = "the HTTP-date form is not the form the gateway sends";
            header = Some "Wed, 21 Oct 2026 07:28:00 GMT";
            ms = None;
          };
          {
            why = "a fraction is not whole seconds";
            header = Some "1.5";
            ms = None;
          };
          {
            why = "a negative number is not a wait";
            header = Some "-1";
            ms = None;
          };
        ];
    }
