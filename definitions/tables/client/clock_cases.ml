open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_clock_cases

let v =
  Author.table "client" "clock-cases" ~stamp
    {
      comment =
        "The time a Xynolog client keeps: every wait it makes, every interval \
         it measures and every jitter it draws follows a clock and a random \
         source its caller controls, so a caller who moves the clock sees each \
         wait end when this table says, and not a millisecond before. How a \
         caller controls them is each ecosystem's own: the runtime's test \
         clock where the runtime owns time (Go's testing/synctest, Tokio's \
         paused clock, the running asyncio loop's clock, a JavaScript test \
         runner's fake timers), and public parameters of the standard types \
         where the ecosystem's waits take them (Kotlin a CoroutineContext, a \
         TimeSource and a Random; Swift a Clock and a RandomNumberGenerator; \
         C# a TimeProvider and a Random); \
         definitions/tables/client/surface.ml's `clock` section names each \
         SDK's. What is outside it: a reading of the wall clock, which \
         compares now with an instant a server stated (a token's `exp`) or \
         stamps a record, reads the platform's wall clock, which moving the \
         caller's clock need not move; and the randomness of a secret (a PKCE \
         verifier, a nonce, a client assertion's `jti`), which stays the \
         platform's cryptographic source. Every SDK runs these cases in its \
         own process, on its own controlled clock, at the timings \
         definitions/tables/client/timing.ml states, never overridden: moving \
         a clock an hour costs nothing. The conformance drivers, which are \
         other processes on real time, do not run them. Every jitter a case \
         draws is the lowest its source can give, so the equal jitter of a \
         step is half the step. A case names its `subject`, which says what \
         the runner builds and what it counts, and what it is (`case`); \
         `given` states what a subject leaves open. Every network a subject \
         speaks over is faked in the runner's process, and answers at once \
         unless the subject says otherwise. Subjects: `refusedStream`: a \
         transport whose gateway refuses every subscribe with 503, with a \
         `Retry-After` of `given.retryAfterSeconds` when stated; it counts \
         subscribe requests. `unansweredStream`: a transport whose gateway \
         never answers a subscribe; it counts subscribe requests. \
         `degradedStream`: as `refusedStream`; it counts the times the \
         transport's state has become `degraded`. `scopeTaken`: a transport \
         whose gateway answers every subscribe with a stream it holds open, \
         carrying no resource's scope; `act` takes a resource's scope; it \
         counts subscribe requests. `scopeLetGo`: as `scopeTaken`, taking a \
         resource's scope once its stream is open, as the case begins; `act` \
         lets it go; it counts subscribe requests. `handoffLinger`: as \
         `scopeTaken`; it counts the connections the client has closed. \
         `renewal`: a session signed in on an access token issued now, by the \
         wall clock, that lives `given.lifetimeSeconds`, whose issuer renews \
         it every time with a token that lives as long, issued when it renews, \
         and whose gateway accepts every token; it counts renewals. \
         `deviceGrant`: a sign-in by the device grant whose issuer answers the \
         device authorization with a code that lives 900 seconds and an \
         `interval` of `given.intervalSeconds` (none when absent), and answers \
         each ask of its token endpoint with the next of `given.answers`, as \
         an `error` beside a 400, the last repeating; it counts asks of the \
         token endpoint. `heldJobStall`: a worker's claims, over a transport \
         that answers `job:claim` with one job, claimed at the case's start; \
         the job reports nothing but what `act` reports, a progress report of \
         that job; it counts the stalls the claims' `stalled` says. \
         `discovery`: `subscribeDiscovery` given `discoveryIntervalMs` as its \
         interval, over a discovery transport that answers its first read with \
         one managed knowledge base and every read after it as unchanged, \
         whose changes are read as they come; it counts reads. \
         `invalidationWindow`: a client observing the `events` query of one \
         resource (definitions/tables/client/refresh.ml), whose every \
         `browse:events-requested` is answered; `act` delivers from the wire a \
         `mark:added` frame of that resource, which refetches the key; it \
         counts `browse:events-requested` requests sent. `saveDebounce`: a \
         cache that keeps its values, through a storage that records each \
         save; `act` sets a value; it counts saves. `jobFollower`: a client's \
         `mark.delegate`, whose follower keeps no stall deadline, over a \
         transport that answers `job:create` with a job and every \
         `job:status-requested` with that job `running`; the job says nothing \
         but what `act` delivers from the wire, a progress report of that job; \
         it counts `job:status-requested` requests sent. `unansweredRequest`: \
         the gateway's health check (`healthCheck`), over a network that never \
         answers it; it counts the times it has failed as unanswered. \
         `unansweredEmit`: one emit, over a network that never answers `POST \
         /bus/emit`; it counts the emit's attempts. `refusedBusRequest`: one \
         bus request of a resource's events (`browse:events-requested`), made \
         with the deadline a request has unasked (`busRequestTimeoutMs`), over \
         a transport whose gateway answers every subscribe with a stream it \
         holds open and refuses every `POST /bus/emit` with 503, with a \
         `Retry-After` of `given.retryAfterSeconds`; it counts the emit's \
         attempts. `timedOutBusRequest`: as `refusedBusRequest`; it counts the \
         times the request has failed as timed out. `jobPoll`: a client's \
         `job.pollUntilComplete` of one job, naming no interval and no limit \
         of its own, over a transport that answers every \
         `job:status-requested` with that job `running`; it counts \
         `job:status-requested` requests sent. `jobPollTimeout`: as `jobPoll`; \
         it counts the times the poll has failed as timed out. \
         `refusedAgentSignIn`: an agent's sign-in (contract/TRANSPORT-HTTP.md \
         § An agent's sign-in), whose issuer grants a token that lives an hour \
         each time it is asked, and whose gateway answers every `GET \
         /api/users/me` with `given.status`; it counts the requests the \
         sign-in has sent, to the issuer and to the gateway. \
         `unreachableAgentSignIn`: as `refusedAgentSignIn`, over a network \
         whose every connection to the gateway fails as it is made; it counts \
         the requests the sign-in has sent, to the issuer and to the gateway, \
         a connection it tried among them. `refusedAgentGrant`: an agent's \
         sign-in whose issuer answers every ask of its token endpoint with \
         `given.status`; it counts the requests the sign-in has sent, to the \
         issuer and to the gateway. `sharedAccountToken`: an agent and a \
         second client of its account, made with one `serviceToken` \
         (contract/TRANSPORT-HTTP.md § An agent's sign-in), whose issuer \
         grants another token each time it is asked, each issued now, by the \
         wall clock, and living an hour, and whose gateway names the agent; \
         the agent is signed in as the case begins; `act`: the second client \
         asks the `serviceToken` for its token, as it does for each of its \
         requests; it counts grants. `refusedAccountToken`: as \
         `sharedAccountToken`, the second client having asked for its token as \
         the case begins; `act`: both are refused the token they hold and name \
         it to have it renewed, at once, and when both are answered the second \
         client names that refused token again; it counts grants. The subject \
         is built, and set going, as the case begins. `steps` run in order: \
         `\"settle\"` lets what is ready run, and what that makes ready, until \
         nothing more is, and moves no time; `pass` settles, then moves the \
         clock, letting what falls due run as it does; `\"act\"` does the \
         subject's action, then settles; `counted` states how many times what \
         the subject counts has happened since the case began, once what is \
         ready has run. A duration is milliseconds, or `{\"timing\": <a name \
         of definitions/tables/client/timing.ml>}` with `times` and `plusMs` \
         to scale and move it, the name of a retry budget followed by `.` and \
         one of its members (`emitRetry.initialDelayMs`). A case states each \
         wait's end as a pair: nothing at a millisecond before it, and the \
         thing counted at it.";
      cases =
        [
          {
            subject = Refused_stream;
            case =
              "a stream the gateway refuses is opened again after half of \
               reconnectMs, then after half of twice it: the backoff doubles";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectMs";
                          times = Some 0.5;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 1 };
                Counted { counted = 3 };
              ];
            given = None;
          };
          {
            subject = Refused_stream;
            case = "the backoff stops doubling at maxReconnectMs";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        { timing = "reconnectMs"; times = None; plus_ms = None };
                  };
                Counted { counted = 3 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 4 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectMs";
                          times = Some 4.;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 5 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "maxReconnectMs";
                          times = Some 0.5;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 5 };
                Pass { pass = Integer 1 };
                Counted { counted = 6 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "maxReconnectMs";
                          times = Some 0.5;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 6 };
                Pass { pass = Integer 1 };
                Counted { counted = 7 };
              ];
            given = None;
          };
          {
            subject = Refused_stream;
            case =
              "a refusal's Retry-After is a floor on the wait before the \
               stream is opened again";
            steps =
              [
                Counted { counted = 1 };
                Pass { pass = Integer 9999 };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
              ];
            given =
              Some
                {
                  retry_after_seconds = Some 10;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = None;
                  status = None;
                };
          };
          {
            subject = Unanswered_stream;
            case =
              "a subscribe the gateway never answers has failed at \
               streamOpenTimeoutMs, and the stream is opened again on the \
               backoff";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "streamOpenTimeoutMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectMs";
                          times = Some 0.5;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
              ];
            given = None;
          };
          {
            subject = Degraded_stream;
            case =
              "a stream that has been reconnecting for degradedThresholdMs is \
               degraded";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "degradedThresholdMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given =
              Some
                {
                  retry_after_seconds = Some 10;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = None;
                  status = None;
                };
          };
          {
            subject = Scope_taken;
            case =
              "a scope taken is carried by a new stream once \
               reconnectDebounceMs has passed";
            steps =
              [
                Counted { counted = 1 };
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectDebounceMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
              ];
            given = None;
          };
          {
            subject = Scope_let_go;
            case =
              "a scope let go is dropped by a new stream once lazyRemoveMs has \
               passed";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectDebounceMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 2 };
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "lazyRemoveMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 1 };
                Counted { counted = 3 };
              ];
            given = None;
          };
          {
            subject = Handoff_linger;
            case =
              "the stream a handoff superseded is read for lingerMs after its \
               successor opens, and closed then";
            steps =
              [
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "reconnectDebounceMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "lingerMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given = None;
          };
          {
            subject = Renewal;
            case =
              "a token that lives fifteen seconds is renewed after \
               minRefreshDelayMs, the floor, and so is each one after it";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "minRefreshDelayMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "minRefreshDelayMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = Some 15;
                  interval_seconds = None;
                  answers = None;
                  status = None;
                };
          };
          {
            subject = Renewal;
            case =
              "a token that lives an hour is renewed refreshBeforeExpMs before \
               it expires, and not two seconds sooner: its claims are whole \
               seconds, so it may have been issued up to a second before now, \
               and the wall clock its expiry is read against moves on while \
               the case runs";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "refreshBeforeExpMs";
                          times = Some (-1.);
                          plus_ms = Some 3598000;
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 2000 };
                Counted { counted = 1 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = Some 3600;
                  interval_seconds = None;
                  answers = None;
                  status = None;
                };
          };
          {
            subject = Device_grant;
            case =
              "an issuer that states no interval is asked every devicePollMs, \
               the first time too";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "devicePollMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "devicePollMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = Some [ "authorization_pending" ];
                  status = None;
                };
          };
          {
            subject = Device_grant;
            case =
              "an issuer that states an interval of none is asked no oftener \
               than devicePollFloorMs";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "devicePollFloorMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = None;
                  interval_seconds = Some 0;
                  answers = Some [ "authorization_pending" ];
                  status = None;
                };
          };
          {
            subject = Device_grant;
            case =
              "slow_down lengthens the wait by deviceSlowDownMs, for every ask \
               after it";
            steps =
              [
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "devicePollMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "devicePollMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "deviceSlowDownMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "devicePollMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "deviceSlowDownMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 1 };
                Counted { counted = 3 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = Some [ "slow_down"; "authorization_pending" ];
                  status = None;
                };
          };
          {
            subject = Held_job_stall;
            case =
              "a held job is said to have stalled at the first check at which \
               its silence is longer than heldJobStallMs, and only once";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "heldJobStallMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "heldJobStallCheckMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "heldJobStallCheckMs";
                          times = Some 3.;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 1 };
              ];
            given = None;
          };
          {
            subject = Held_job_stall;
            case = "a progress report starts the held job's silence again";
            steps =
              [
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "heldJobStallCheckMs";
                          times = Some 1e+01;
                          plus_ms = None;
                        };
                  };
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "heldJobStallMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "heldJobStallCheckMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given = None;
          };
          {
            subject = Discovery;
            case =
              "the discovery document is read at once, and again after each \
               interval";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "discoveryIntervalMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "discoveryIntervalMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 3 };
              ];
            given = None;
          };
          {
            subject = Invalidation_window;
            case =
              "the first invalidation of a key refetches at once, those inside \
               its window refetch once when it closes, and one after the \
               window at once";
            steps =
              [
                Counted { counted = 1 };
                String Act;
                Counted { counted = 2 };
                String Act;
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "invalidationWindowMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 1 };
                Counted { counted = 3 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "invalidationWindowMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 3 };
                String Act;
                Counted { counted = 4 };
              ];
            given = None;
          };
          {
            subject = Save_debounce;
            case = "a cache saves its values saveDebounceMs after they changed";
            steps =
              [
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "saveDebounceMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given = None;
          };
          {
            subject = Save_debounce;
            case =
              "the wait before a save starts again at each change, so a burst \
               of changes is one save";
            steps =
              [
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "saveDebounceMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "saveDebounceMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given = None;
          };
          {
            subject = Job_follower;
            case =
              "a followed job silent for jobSilenceMs is asked for its status, \
               then every jobStatusPollMs, and a frame of it starts the \
               silence again";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobSilenceMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobStatusPollMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
                String Act;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobSilenceMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 1 };
                Counted { counted = 3 };
              ];
            given = None;
          };
          {
            subject = Unanswered_request;
            case =
              "a request the gateway never answers fails at \
               httpRequestTimeoutMs, and is not made again";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "httpRequestTimeoutMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given = None;
          };
          {
            subject = Unanswered_emit;
            case =
              "each attempt of an emit the gateway never answers ends at \
               emitTimeoutMs, and the next is made on emitRetry's backoff, \
               which doubles";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "emitTimeoutMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "emitRetry.initialDelayMs";
                          times = Some 0.5;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "emitTimeoutMs";
                          times = None;
                          plus_ms = None;
                        };
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "emitRetry.initialDelayMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 1 };
                Counted { counted = 3 };
              ];
            given = None;
          };
          {
            subject = Refused_bus_request;
            case =
              "a bus request's emit the gateway refuses is made again once the \
               refusal's Retry-After has passed, and given up when the \
               request's deadline falls due at busRequestTimeoutMs: the \
               attempt the next Retry-After puts after the deadline is never \
               made, nor any after it";
            steps =
              [
                Counted { counted = 1 };
                Pass { pass = Integer 19999 };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "busRequestTimeoutMs";
                          times = None;
                          plus_ms = Some (-20000);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 10000 };
                Counted { counted = 2 };
                Pass { pass = Integer 20000 };
                Counted { counted = 2 };
              ];
            given =
              Some
                {
                  retry_after_seconds = Some 20;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = None;
                  status = None;
                };
          };
          {
            subject = Timed_out_bus_request;
            case =
              "a bus request whose emit the gateway refuses fails as timed out \
               at busRequestTimeoutMs, while its emit still has attempts left: \
               the request's deadline covers its emit";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "busRequestTimeoutMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given =
              Some
                {
                  retry_after_seconds = Some 20;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = None;
                  status = None;
                };
          };
          {
            subject = Job_poll;
            case =
              "a job's pollUntilComplete that names no interval asks for the \
               job's status at once, then every jobPollMs";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobPollMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 1 };
                Pass { pass = Integer 1 };
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobPollMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 2 };
                Pass { pass = Integer 1 };
                Counted { counted = 3 };
              ];
            given = None;
          };
          {
            subject = Job_poll_timeout;
            case =
              "a job's pollUntilComplete that names no limit fails as timed \
               out at jobPollTimeoutMs from its first ask, not at an ask after \
               it";
            steps =
              [
                Counted { counted = 0 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobPollTimeoutMs";
                          times = None;
                          plus_ms = Some (-1);
                        };
                  };
                Counted { counted = 0 };
                Pass { pass = Integer 1 };
                Counted { counted = 1 };
              ];
            given = None;
          };
          {
            subject = Refused_agent_sign_in;
            case =
              "a gateway that answers an agent's naming request with 503 is \
               asked once, after one grant, and neither is made again after \
               requestRetryPauseMs";
            steps =
              [
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "requestRetryPauseMs";
                          times = Some 1e+01;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 2 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = None;
                  status = Some 503;
                };
          };
          {
            subject = Refused_agent_sign_in;
            case =
              "a gateway that refuses the token an agent was just granted is \
               asked once, and no token is granted again to ask it with";
            steps =
              [
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "requestRetryPauseMs";
                          times = Some 1e+01;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 2 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = None;
                  status = Some 401;
                };
          };
          {
            subject = Unreachable_agent_sign_in;
            case =
              "a gateway an agent cannot reach is tried once, after one grant, \
               and neither is made again after requestRetryPauseMs";
            steps =
              [
                Counted { counted = 2 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "requestRetryPauseMs";
                          times = Some 1e+01;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 2 };
              ];
            given = None;
          };
          {
            subject = Refused_agent_grant;
            case =
              "an issuer that answers an agent's grant with 503 is asked once, \
               and the gateway is not asked";
            steps =
              [
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "refreshRetry.maxDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Counted { counted = 1 };
              ];
            given =
              Some
                {
                  retry_after_seconds = None;
                  lifetime_seconds = None;
                  interval_seconds = None;
                  answers = None;
                  status = Some 503;
                };
          };
          {
            subject = Shared_account_token;
            case =
              "an agent and another client of its account sign in on one \
               grant, and a token that falls due is renewed for both by one";
            steps =
              [
                Counted { counted = 1 };
                String Act;
                Counted { counted = 1 };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "refreshBeforeExpMs";
                          times = Some (-1.);
                          plus_ms = Some 3598000;
                        };
                  };
                String Act;
                Counted { counted = 1 };
                Pass { pass = Integer 2000 };
                Counted { counted = 2 };
                String Act;
                Counted { counted = 2 };
              ];
            given = None;
          };
          {
            subject = Refused_account_token;
            case =
              "a token an agent and another client of its account are both \
               refused is renewed by one grant, however many times it is named";
            steps =
              [
                Counted { counted = 1 };
                String Act;
                Counted { counted = 2 };
                String Act;
                Counted { counted = 3 };
              ];
            given = None;
          };
        ];
    }
