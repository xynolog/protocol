open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Session_cases

let v =
  Author.table "session" "cases" ~stamp
    {
      comment =
        "How a client holds a session, as every SDK must compute it. \
         `refreshSchedule`: how long to wait before renewing an access token, \
         from its own claims. The margin before expiry is half the token's \
         lifetime (`exp - iat`, or the time remaining when there is no `iat`), \
         capped at 300 seconds; the wait is never under 10 seconds; a token \
         with no readable `exp` schedules nothing (`delay` null). A wait is \
         for the token it was counted from: when it runs out, whatever renews \
         on this schedule, a session or an agent, renews that token only while \
         it is still the one held. A token renewed some other way meanwhile \
         has a wait of its own, so a wait that ran out for a token since \
         replaced renews nothing. Times are in seconds; a row gives the \
         token's `claims`, which a runner puts in any JWT, or a literal \
         `token`. `tokenExpiry`: reading `exp` out of a token. A JWT's \
         segments are base64url without padding, and its payload is UTF-8, so \
         a reader that assumes plain base64 or ASCII fails for the accounts \
         whose names produce `-`, `_` or a multi-byte character. A payload \
         that holds a bare `NaN` or `Infinity` is no JSON, and has no `exp`. \
         Nor has one whose `exp` is past the greatest double, as `1e400` is: \
         it is no number a reader holds (contract/TRANSPORT-CONTRACT.md § The \
         transport). What a session says, it says once on its errors stream \
         (definitions/tables/client/surface.ml, the session unit's `errors`); \
         it takes no callback for it. `startup`: what a session does with the \
         credential it finds stored, when it starts. It asks the gateway who \
         the token is. The ask is a read, which contract/TRANSPORT-CONTRACT.md \
         § Failures governs: one that got no answer, its connection failed or \
         closed before any response came, is sent once more, unlike an agent's \
         naming request (contract/TRANSPORT-HTTP.md § An agent's sign-in), and \
         the two are one ask. A token the gateway refuses is renewed at the \
         issuer once and asked about once more; a token the issuer has just \
         issued and the gateway refuses is final, because renewing again \
         cannot change the answer, and the session ends as \
         `session.credential-refused`. So a session asks at most twice and \
         renews at most once, whatever the gateway and the issuer answer. A \
         stored token that has expired is renewed before anyone is asked, and \
         only the issuer's refusal forgets it, with nothing said, because \
         there was no session to end. A renewal that got no answer keeps it: \
         the session starts with no token and says why as \
         `session.auth-failed`. Whenever a session renews, at its start, on \
         its schedule or when the gateway refuses its token, only the issuer's \
         refusal ends it and forgets what is stored. Every renewal is handed \
         the token it renews, so that what keeps the sign-in can tell a \
         renewal another writer has made already from one it must make: the \
         token the session holds, expired or not, the token found stored at \
         the start though it has expired, and, once a renewal that got no \
         answer has left the session none, the token that renewal was for. A \
         session hands none only when it has held none. So in every row each \
         renewal is handed the token the row stored, and a runner fails a \
         renewal handed any other. A renewal that got no answer leaves it no \
         usable token and keeps what is stored: it says why as \
         `session.refresh-exhausted` (at the start, `session.auth-failed`), \
         and tells `onAuthFailed` nothing, because the session is not over. It \
         renews again when a request is refused, and on its own on the \
         reconnect backoff of definitions/tables/client/timing.ml: each wait \
         is the equal jitter of its step (half the step, and a random share of \
         the other half), the step `reconnectMs` doubling to `maxReconnectMs`, \
         until a renewal is made or refused, a token arrives some other way, \
         or the session ends. Such a renewal asks nobody, but one that is made \
         while nobody has said who the session's token is asks the gateway \
         once, as the start would have, and keeps the answer. A row scripts \
         both: `stored` is the access token found (`unexpired`, `expired`, or \
         `none`), `gateway` what the gateway answers each time it is asked \
         (`accepts`, `refuses`: its credential refused, a 401 or a 429 whose \
         `code` is `refusal-rate` (contract/TRANSPORT-CONTRACT.md § A refused \
         credential), which every SDK reports as `unauthorized`, \
         `unreachable`: no usable answer, which a runner gives as a 503, an \
         answer, so that no ask is sent again) and `issuer` what the issuer \
         answers each renewal (`renews`, `refuses`: an answer the `refresh` \
         rule of definitions/tables/retry/rules.ml does not try again, which \
         every SDK reports as the sign-in code `exchange` with the issuer's \
         status, `unreachable`: no answer, or only answers that rule tries \
         again, until the retry budget was spent); the last answer of each \
         repeats, so a runner must fail a session that asks more than `asks` \
         times or renews more than `renewals`, counting `asks` as the requests \
         its gateway is sent, never as the calls the session makes. `ends` is \
         `signed-in` (a token, and who the gateway last said it is), \
         `signed-out` (neither) or `unconfirmed` (a token, and nobody to say \
         who it is). A session that ends `signed-out` and keeps nothing asks \
         neither of them anything afterwards, however long it is held. A row \
         that ends `signed-out` and kept what is stored states `then`: the \
         `asks`, `renewals` and `ends` it comes to once it has renewed once \
         more on its own. That renewal falls due by `reconnectMs` at the \
         latest, and a second no sooner than half as long again, so a runner \
         holds the session for six fifths of `reconnectMs`, never for exactly \
         the longest a jittered wait can be; the issuer's answers go on as \
         `issuer` scripts them. `told` is the reason a session gives \
         `onAuthFailed` when it ends, one of the values of the table's own \
         `told`, and `error` the code reported, each null when there is none. \
         The table's `told` names that vocabulary's schema, \
         definitions/schemas/session/session_end_reason.ml, each SDK's \
         `SessionEndReason`: every row tells one of its values or nothing, and \
         every value is told by some row. A reason is not a sentence: what a \
         person reads is the host's to say, in their language; `kept` is \
         whether a session is still stored. `refusal`: what a session that is \
         already running does when the gateway refuses a token, which is when \
         its transport asks it to `refresh` and tells it the token refused. \
         `refused` is which token that was: `held`, the token the session \
         holds, or `replaced`, one it held before it was given the token it \
         holds, which a refusal that arrives after the session renewed names. \
         A refusal of a token the session has replaced was answered already: \
         the token it holds is given, and nothing is renewed or asked, so a \
         refusal that arrives late costs no second renewal. A refusal of the \
         token it holds follows the rule `startup` has: the token is renewed \
         once and the gateway is asked who the new one is, and its answer is \
         who is signed in, and a token the issuer has just issued and the \
         gateway refuses ends the session as `session.credential-refused`. So \
         one refusal costs at most one renewal and one ask. Refusals met while \
         a renewal is under way wait on that one renewal. A close, a session's \
         or an agent's, gives each refusal waiting on it no token at once, as \
         when the issuer gives none, and the closed session takes nothing that \
         renewal brings: the token is not made its own, and nothing is asked \
         or ended on it. An agent's renewal ends at the close. A kept \
         sign-in's runs to its end, and the token pair it brings is written \
         where the sign-in is kept, as any renewal's is, because an issuer \
         that rotates refresh tokens has spent the old one once it answers; a \
         close that can be waited on returns once that renewal has ended. Once \
         closed, a refusal is given no token, whatever token it refused, and \
         the issuer is not asked. A row's session started signed in, on a \
         stored token the gateway accepted; `issuer` is what the issuer \
         answers the renewal and `gateway` what the gateway answers when asked \
         who the renewed token is, each as in `startup`. `asks` and `renewals` \
         count from the refusal on, and `given` is whether `refresh` gives a \
         token, which is then the token the session holds. A gateway that \
         cannot be asked refuses nothing: the renewed token is given, and \
         nothing is said. A renewal the session makes on its own schedule \
         follows no refusal, and asks nobody. Every runner runs all four \
         parts, `refreshSchedule`, `tokenExpiry`, `startup` and `refusal`, and \
         fails on a difference.";
      told =
        Author.schema
          ~ref_:(Author.ref Definitions_schemas.Session_end_reason.v)
          ();
      refresh_schedule =
        [
          {
            why =
              "an hour-long token just issued is renewed 300 seconds before it \
               expires: the margin's ceiling";
            claims = Some { iat = Some 1800000000; exp = Some 1800003600 };
            token = None;
            now = 1800000000;
            delay = Some 3300;
          };
          {
            why =
              "a five-minute token is renewed at half its life, not at once: a \
               fixed 300-second margin equals this lifetime and schedules a \
               renewal for the moment of issue, forever";
            claims = Some { iat = Some 1800000000; exp = Some 1800000300 };
            token = None;
            now = 1800000000;
            delay = Some 150;
          };
          {
            why = "a one-minute token is renewed at half its life";
            claims = Some { iat = Some 1800000000; exp = Some 1800000060 };
            token = None;
            now = 1800000000;
            delay = Some 30;
          };
          {
            why =
              "a ten-minute token sits where half its life equals the ceiling";
            claims = Some { iat = Some 1800000000; exp = Some 1800000600 };
            token = None;
            now = 1800000000;
            delay = Some 300;
          };
          {
            why =
              "the margin comes from the lifetime the issuer chose, not from \
               what remains of it";
            claims = Some { iat = Some 1800000000; exp = Some 1800003600 };
            token = None;
            now = 1800001800;
            delay = Some 1500;
          };
          {
            why = "a token past its renewal point waits the floor, never zero";
            claims = Some { iat = Some 1800000000; exp = Some 1800003600 };
            token = None;
            now = 1800003500;
            delay = Some 10;
          };
          {
            why =
              "an expired token waits the floor: one attempt per interval, not \
               a loop";
            claims = Some { iat = Some 1800000000; exp = Some 1800003600 };
            token = None;
            now = 1800003650;
            delay = Some 10;
          };
          {
            why =
              "a token shorter than twice the floor waits the floor, though \
               that is past its half-life";
            claims = Some { iat = Some 1800000000; exp = Some 1800000012 };
            token = None;
            now = 1800000000;
            delay = Some 10;
          };
          {
            why =
              "with no iat the lifetime is what remains, and half of it is \
               still bounded";
            claims = Some { iat = None; exp = Some 1800000100 };
            token = None;
            now = 1800000000;
            delay = Some 50;
          };
          {
            why = "with no iat and a long time remaining the ceiling applies";
            claims = Some { iat = None; exp = Some 1800003600 };
            token = None;
            now = 1800000000;
            delay = Some 3300;
          };
          {
            why = "a token with no exp schedules nothing";
            claims = Some { iat = Some 1800000000; exp = None };
            token = None;
            now = 1800000000;
            delay = None;
          };
          {
            why = "a token that is not a JWT schedules nothing";
            claims = None;
            token = Some "not-a-jwt";
            now = 1800000000;
            delay = None;
          };
        ];
      token_expiry =
        [
          {
            why =
              "an ASCII payload, whose length is not a multiple of four: JWTs \
               omit the padding";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJhbGljZSIsImV4cCI6MTkwMDAwMDAwMH0.c2lnbmF0dXJl";
            exp = Some 1900000000;
          };
          {
            why =
              "a payload whose base64url spelling contains `_`: the name is \
               Zoë Fauré";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJuYW1lIjoiWm_DqyBGYXVyw6kiLCJleHAiOjE5MDAwMDAwMDB9.c2lnbmF0dXJl";
            exp = Some 1900000000;
          };
          {
            why =
              "a payload whose base64url spelling contains `-`: the name is \
               O’Connor, with a typographic apostrophe";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJuYW1lIjoiT-KAmUNvbm5vciIsImV4cCI6MTkwMDAwMDAwMH0.c2lnbmF0dXJl";
            exp = Some 1900000000;
          };
          {
            why = "a payload with no exp";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJhbGljZSJ9.c2lnbmF0dXJl";
            exp = None;
          };
          {
            why = "two segments are not a JWT";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE5MDAwMDAwMDB9";
            exp = None;
          };
          {
            why = "a payload that is not base64url";
            token = "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.!!!.c2lnbmF0dXJl";
            exp = None;
          };
          {
            why = "a payload that is not JSON";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.bm90IGpzb24.c2lnbmF0dXJl";
            exp = None;
          };
          {
            why =
              "a payload that holds a bare NaN as its exp is not JSON: it has \
               no exp, not one that never comes";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJhbGljZSIsImV4cCI6TmFOfQ.c2lnbmF0dXJl";
            exp = None;
          };
          {
            why =
              "a payload that holds a bare Infinity as its exp is not JSON \
               either";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJhbGljZSIsImV4cCI6SW5maW5pdHl9.c2lnbmF0dXJl";
            exp = None;
          };
          {
            why =
              "a payload whose exp is past the greatest double holds no number \
               a reader holds: it has no exp, not one that never comes";
            token =
              "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJhbGljZSIsImV4cCI6MWU0MDB9.c2lnbmF0dXJl";
            exp = None;
          };
        ];
      startup =
        [
          {
            why = "nothing stored: nobody is asked, and nothing is said";
            stored = None;
            gateway = [ Accepts ];
            issuer = [ Renews ];
            asks = 0;
            renewals = 0;
            ends = Signed_out;
            told = None;
            error = None;
            kept = false;
            then_ = None;
          };
          {
            why = "a stored token the gateway accepts is the session's";
            stored = Unexpired;
            gateway = [ Accepts ];
            issuer = [ Renews ];
            asks = 1;
            renewals = 0;
            ends = Signed_in;
            told = None;
            error = None;
            kept = true;
            then_ = None;
          };
          {
            why =
              "a token the gateway refuses is renewed once and asked about \
               again";
            stored = Unexpired;
            gateway = [ Refuses; Accepts ];
            issuer = [ Renews ];
            asks = 2;
            renewals = 1;
            ends = Signed_in;
            told = None;
            error = None;
            kept = true;
            then_ = None;
          };
          {
            why =
              "a token the gateway refuses and the issuer will not renew: the \
               session has expired";
            stored = Unexpired;
            gateway = [ Refuses ];
            issuer = [ Refuses ];
            asks = 1;
            renewals = 1;
            ends = Signed_out;
            told = Some Expired;
            error = Some "session.refresh-exhausted";
            kept = false;
            then_ = None;
          };
          {
            why =
              "the gateway refuses every token the issuer goes on issuing: \
               asked twice, renewed once, and over";
            stored = Unexpired;
            gateway = [ Refuses ];
            issuer = [ Renews ];
            asks = 2;
            renewals = 1;
            ends = Signed_out;
            told = Some Refused;
            error = Some "session.credential-refused";
            kept = false;
            then_ = None;
          };
          {
            why =
              "a stored token that has expired is renewed before anyone is \
               asked";
            stored = Expired;
            gateway = [ Accepts ];
            issuer = [ Renews ];
            asks = 1;
            renewals = 1;
            ends = Signed_in;
            told = None;
            error = None;
            kept = true;
            then_ = None;
          };
          {
            why =
              "an expired token the issuer will not renew is forgotten, and \
               nothing is said: there was no session to end";
            stored = Expired;
            gateway = [ Accepts ];
            issuer = [ Refuses ];
            asks = 0;
            renewals = 1;
            ends = Signed_out;
            told = None;
            error = None;
            kept = false;
            then_ = None;
          };
          {
            why =
              "an expired token whose renewal got no answer is kept: the \
               session starts with no token, says why, and renews it when a \
               request is refused";
            stored = Expired;
            gateway = [ Accepts ];
            issuer = [ Unreachable ];
            asks = 0;
            renewals = 1;
            ends = Signed_out;
            told = None;
            error = Some "session.auth-failed";
            kept = true;
            then_ = Some { asks = 0; renewals = 2; ends = Signed_out };
          };
          {
            why =
              "an expired token whose renewal got no answer, renewed on the \
               backoff: nobody has said who it is, so the gateway is asked \
               once";
            stored = Expired;
            gateway = [ Accepts ];
            issuer = [ Unreachable; Renews ];
            asks = 0;
            renewals = 1;
            ends = Signed_out;
            told = None;
            error = Some "session.auth-failed";
            kept = true;
            then_ = Some { asks = 1; renewals = 2; ends = Signed_in };
          };
          {
            why =
              "an expired token is renewed and the gateway refuses the new \
               one: it was just issued, so it is not renewed again";
            stored = Expired;
            gateway = [ Refuses ];
            issuer = [ Renews ];
            asks = 1;
            renewals = 1;
            ends = Signed_out;
            told = Some Refused;
            error = Some "session.credential-refused";
            kept = false;
            then_ = None;
          };
          {
            why =
              "a gateway that cannot be asked refuses nothing: the token is \
               kept, and the failure is said";
            stored = Unexpired;
            gateway = [ Unreachable ];
            issuer = [ Renews ];
            asks = 1;
            renewals = 0;
            ends = Unconfirmed;
            told = None;
            error = Some "session.auth-failed";
            kept = true;
            then_ = None;
          };
          {
            why =
              "a token the gateway refuses, whose renewal got no answer: the \
               session holds no token, keeps what is stored, and says why";
            stored = Unexpired;
            gateway = [ Refuses ];
            issuer = [ Unreachable ];
            asks = 1;
            renewals = 1;
            ends = Signed_out;
            told = None;
            error = Some "session.refresh-exhausted";
            kept = true;
            then_ = Some { asks = 1; renewals = 2; ends = Signed_out };
          };
          {
            why =
              "the renewed token could not be asked about: it is kept, and the \
               failure is said";
            stored = Unexpired;
            gateway = [ Refuses; Unreachable ];
            issuer = [ Renews ];
            asks = 2;
            renewals = 1;
            ends = Unconfirmed;
            told = None;
            error = Some "session.auth-failed";
            kept = true;
            then_ = None;
          };
        ];
      refusal =
        [
          {
            why =
              "the gateway accepts the renewed token: the session goes on as \
               whoever the gateway says it is, and the request can be made \
               again";
            refused = Held;
            issuer = [ Renews ];
            gateway = [ Accepts ];
            asks = 1;
            renewals = 1;
            given = true;
            ends = Signed_in;
            told = None;
            error = None;
            kept = true;
            then_ = None;
          };
          {
            why =
              "the gateway refuses the renewed token too: it was just issued, \
               so the session is over";
            refused = Held;
            issuer = [ Renews ];
            gateway = [ Refuses ];
            asks = 1;
            renewals = 1;
            given = false;
            ends = Signed_out;
            told = Some Refused;
            error = Some "session.credential-refused";
            kept = false;
            then_ = None;
          };
          {
            why =
              "the issuer will not renew: the session has expired, and nobody \
               is asked";
            refused = Held;
            issuer = [ Refuses ];
            gateway = [ Accepts ];
            asks = 0;
            renewals = 1;
            given = false;
            ends = Signed_out;
            told = Some Expired;
            error = Some "session.refresh-exhausted";
            kept = false;
            then_ = None;
          };
          {
            why =
              "the renewal got no answer: the session holds no token, keeps \
               what is stored, and says why; the next refusal renews again";
            refused = Held;
            issuer = [ Unreachable ];
            gateway = [ Accepts ];
            asks = 0;
            renewals = 1;
            given = false;
            ends = Signed_out;
            told = None;
            error = Some "session.refresh-exhausted";
            kept = true;
            then_ = Some { asks = 0; renewals = 2; ends = Signed_out };
          };
          {
            why =
              "the renewal got no answer, and is made on the backoff: the \
               gateway has said who the session is, so nobody is asked";
            refused = Held;
            issuer = [ Unreachable; Renews ];
            gateway = [ Accepts ];
            asks = 0;
            renewals = 1;
            given = false;
            ends = Signed_out;
            told = None;
            error = Some "session.refresh-exhausted";
            kept = true;
            then_ = Some { asks = 0; renewals = 2; ends = Signed_in };
          };
          {
            why =
              "a gateway that cannot be asked refuses nothing: the renewed \
               token is given, and nothing is said";
            refused = Held;
            issuer = [ Renews ];
            gateway = [ Unreachable ];
            asks = 1;
            renewals = 1;
            given = true;
            ends = Signed_in;
            told = None;
            error = None;
            kept = true;
            then_ = None;
          };
          {
            why =
              "the gateway refused a token the session has already replaced, a \
               refusal that arrives after the session renewed: the token the \
               session holds is given, and nothing is renewed or asked";
            refused = Replaced;
            issuer = [ Renews ];
            gateway = [ Accepts ];
            asks = 0;
            renewals = 0;
            given = true;
            ends = Signed_in;
            told = None;
            error = None;
            kept = true;
            then_ = None;
          };
        ];
    }
