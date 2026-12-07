open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Sign_in_store_cases

let v =
  Author.table "sign-in-store" "cases" ~stamp
    {
      comment =
        "Three tables, which each SDK that reads the store runs. `cases`: \
         where the launcher's state home is: the directory that holds \
         tokens.json (and the launcher's own stack.json and \
         discovery/kbs.json). Every program that finds those files computes it \
         the same way. `os` is the System the state home is on: `macos`, \
         `windows`, or `other`, any other system; `home` is the home directory \
         (HOME, or USERPROFILE on Windows), `xdgStateHome` is XDG_STATE_HOME, \
         null when it is not set, and `localAppData` is LOCALAPPDATA, left out \
         when it is not set. `dir` null means there is no state home, and \
         nothing is read or written. `dir` is written with the system's own \
         separator, whatever system computes it: a backslash on Windows, a \
         slash elsewhere. Each SDK runs every case against its reader of the \
         state home, which is given what the environment says and reads none \
         itself: a program that finds its state home through an SDK's reads \
         the environment for it. `renewals`: what a renewal of a kept sign-in \
         writes and gives, when other programs renew the same stack and sign \
         it out (definitions/schemas/sign_in_store/README.md, Renewing it). A \
         row's store holds `kept` for the stack when the row begins, and its \
         renewer holds the access token `holding`, null for none: the one the \
         gateway refused, the one due, or the one found expired at a session's \
         start (definitions/tables/session/cases.ml). `meanwhile` is what \
         another program does to the stack's sign-in, null for nothing: it \
         `renews` (its own renewal, or a sign-in again), leaving `theirs`, or \
         it `signs-out`; `before` the renewal reads the store, or `during` the \
         renewal's grant, after its read and before its write. The issuer \
         answers a grant with `issues`, which has no `refreshToken` when the \
         issuer rotates none. `spends` is the refresh token the renewal's \
         grant presents to the issuer, null when it makes no grant; a runner \
         fails a renewal that makes more than one. `leaves` is what the store \
         then holds for the stack, null for nothing, and `gives` the access \
         token the renewal gives its holder, null for none. A sign-in here is \
         its `token` and its `refreshToken`; a runner keeps the rest as a \
         sign-in learns it. Each access token is a name: a runner mints a \
         distinct JWT for each, naming who signed in and at which issuer \
         (`email`, `iss`) and expiring an hour from now, or an hour ago when \
         the row lists it in `expired`. A refresh token is its name. Every \
         store each SDK has, the one on disk and the one in memory, runs every \
         row, through that SDK's renewal. `layout`: the text the store is \
         written as, and the files it is not \
         (definitions/schemas/sign_in_store/README.md, Its text). A row's \
         `read` is the text tokens.json holds when the row begins, and the \
         runner forgets the stack `local:gone` through that SDK's store, so a \
         row the store is written in holds a member for that stack. `written` \
         is the text tokens.json then holds, byte for byte. Null means \
         tokens.json is no document: the store refuses the change, and \
         tokens.json is still `read`, with no temporary file left beside it; \
         and the runner then reads the stack `local:gone` from it, as a reader \
         that only reads does, and that read fails too, never taking the file \
         for an empty store. Each SDK runs every row against its store on \
         disk; the TypeScript SDK's, through the files it is given.";
      cases =
        [
          {
            why = "macOS: the application-support directory";
            os = Macos;
            home = Some "/Users/alice";
            xdg_state_home = None;
            local_app_data = None;
            dir = Some "/Users/alice/Library/Application Support/xynolog";
          };
          {
            why = "macOS does not read XDG_STATE_HOME";
            os = Macos;
            home = Some "/Users/alice";
            xdg_state_home = Some "/var/state";
            local_app_data = None;
            dir = Some "/Users/alice/Library/Application Support/xynolog";
          };
          {
            why = "elsewhere, XDG_STATE_HOME when it is set";
            os = Other;
            home = Some "/home/alice";
            xdg_state_home = Some "/var/state";
            local_app_data = None;
            dir = Some "/var/state/xynolog";
          };
          {
            why = "elsewhere, ~/.local/state when it is not";
            os = Other;
            home = Some "/home/alice";
            xdg_state_home = None;
            local_app_data = None;
            dir = Some "/home/alice/.local/state/xynolog";
          };
          {
            why = "an empty XDG_STATE_HOME is one that is not set";
            os = Other;
            home = Some "/home/alice";
            xdg_state_home = Some "";
            local_app_data = None;
            dir = Some "/home/alice/.local/state/xynolog";
          };
          {
            why =
              "with no home there is no state home, even where XDG_STATE_HOME \
               is set";
            os = Other;
            home = None;
            xdg_state_home = Some "/var/state";
            local_app_data = None;
            dir = None;
          };
          {
            why = "an empty home is no home";
            os = Other;
            home = Some "";
            xdg_state_home = None;
            local_app_data = None;
            dir = None;
          };
          {
            why = "macOS with no home has no state home";
            os = Macos;
            home = None;
            xdg_state_home = None;
            local_app_data = None;
            dir = None;
          };
          {
            why = "Windows: the local application-data directory";
            os = Windows;
            home = Some "C:\\Users\\alice";
            xdg_state_home = None;
            local_app_data = Some "C:\\Users\\alice\\AppData\\Local";
            dir = Some "C:\\Users\\alice\\AppData\\Local\\xynolog";
          };
          {
            why = "Windows follows LOCALAPPDATA where it is not under the home";
            os = Windows;
            home = Some "C:\\Users\\alice";
            xdg_state_home = None;
            local_app_data = Some "D:\\Profiles\\alice\\Local";
            dir = Some "D:\\Profiles\\alice\\Local\\xynolog";
          };
          {
            why = "Windows does not read XDG_STATE_HOME";
            os = Windows;
            home = Some "C:\\Users\\alice";
            xdg_state_home = Some "D:\\state";
            local_app_data = Some "C:\\Users\\alice\\AppData\\Local";
            dir = Some "C:\\Users\\alice\\AppData\\Local\\xynolog";
          };
          {
            why =
              "Windows, when LOCALAPPDATA is not set: where it is by default, \
               under the home";
            os = Windows;
            home = Some "C:\\Users\\alice";
            xdg_state_home = None;
            local_app_data = None;
            dir = Some "C:\\Users\\alice\\AppData\\Local\\xynolog";
          };
          {
            why = "an empty LOCALAPPDATA is one that is not set";
            os = Windows;
            home = Some "C:\\Users\\alice";
            xdg_state_home = None;
            local_app_data = Some "";
            dir = Some "C:\\Users\\alice\\AppData\\Local\\xynolog";
          };
          {
            why =
              "Windows with no home has no state home, even where LOCALAPPDATA \
               is set";
            os = Windows;
            home = None;
            xdg_state_home = None;
            local_app_data = Some "C:\\Users\\alice\\AppData\\Local";
            dir = None;
          };
          {
            why = "elsewhere, LOCALAPPDATA is not read";
            os = Other;
            home = Some "/home/alice";
            xdg_state_home = None;
            local_app_data = Some "C:\\Users\\alice\\AppData\\Local";
            dir = Some "/home/alice/.local/state/xynolog";
          };
        ];
      renewals =
        [
          {
            why =
              "a renewal keeps what the issuer issued for the refresh token it \
               spent, and gives the new access token";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile = None;
            expired = [];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = Some "refresh-1";
            leaves = Some { token = "access-2"; refresh_token = "refresh-2" };
            gives = Some "access-2";
          };
          {
            why =
              "an issuer that rotates no refresh token issues none: the one \
               spent is kept beside the new access token";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile = None;
            expired = [];
            issues = { token = "access-2"; refresh_token = None };
            spends = Some "refresh-1";
            leaves = Some { token = "access-2"; refresh_token = "refresh-1" };
            gives = Some "access-2";
          };
          {
            why =
              "a renewal another program made while this one's grant was in \
               flight stands: this one's tokens are dropped, and it goes on \
               with the kept access token";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile =
              Some
                {
                  when_ = During;
                  does = Renews;
                  theirs =
                    Some { token = "access-9"; refresh_token = "refresh-9" };
                };
            expired = [];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = Some "refresh-1";
            leaves = Some { token = "access-9"; refresh_token = "refresh-9" };
            gives = Some "access-9";
          };
          {
            why =
              "at an issuer that rotates no refresh token, another program's \
               renewal during this one's grant leaves the refresh token this \
               one spent, and still stands: what is kept is no longer what \
               this renewal read";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile =
              Some
                {
                  when_ = During;
                  does = Renews;
                  theirs =
                    Some { token = "access-9"; refresh_token = "refresh-1" };
                };
            expired = [];
            issues = { token = "access-2"; refresh_token = None };
            spends = Some "refresh-1";
            leaves = Some { token = "access-9"; refresh_token = "refresh-1" };
            gives = Some "access-9";
          };
          {
            why =
              "another program renewed before this renewal read the store: the \
               kept access token is not the one held and has not expired, so \
               it is given as it is, and no grant is made";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile =
              Some
                {
                  when_ = Before;
                  does = Renews;
                  theirs =
                    Some { token = "access-9"; refresh_token = "refresh-9" };
                };
            expired = [];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = None;
            leaves = Some { token = "access-9"; refresh_token = "refresh-9" };
            gives = Some "access-9";
          };
          {
            why =
              "another program renewed before this renewal read the store, and \
               the access token it left has expired: the refresh token it left \
               is spent";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile =
              Some
                {
                  when_ = Before;
                  does = Renews;
                  theirs =
                    Some { token = "access-9"; refresh_token = "refresh-9" };
                };
            expired = [ "access-9" ];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = Some "refresh-9";
            leaves = Some { token = "access-2"; refresh_token = "refresh-2" };
            gives = Some "access-2";
          };
          {
            why =
              "a session at its start renews the kept access token it found \
               expired: it is the token held, so its refresh token is spent";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile = None;
            expired = [ "access-1" ];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = Some "refresh-1";
            leaves = Some { token = "access-2"; refresh_token = "refresh-2" };
            gives = Some "access-2";
          };
          {
            why =
              "a renewer that holds no token renews a kept access token that \
               has expired";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = None;
            meanwhile = None;
            expired = [ "access-1" ];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = Some "refresh-1";
            leaves = Some { token = "access-2"; refresh_token = "refresh-2" };
            gives = Some "access-2";
          };
          {
            why =
              "a stack signed out while the renewal's grant was in flight \
               stays signed out: nothing is written back, and the new access \
               token is given to nobody";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile = Some { when_ = During; does = Signs_out; theirs = None };
            expired = [];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = Some "refresh-1";
            leaves = None;
            gives = None;
          };
          {
            why =
              "a stack signed out before the renewal read the store has \
               nothing to renew: no grant is made, and nothing is given";
            kept = { token = "access-1"; refresh_token = "refresh-1" };
            holding = Some "access-1";
            meanwhile = Some { when_ = Before; does = Signs_out; theirs = None };
            expired = [];
            issues = { token = "access-2"; refresh_token = Some "refresh-2" };
            spends = None;
            leaves = None;
            gives = None;
          };
        ];
      layout =
        [
          {
            why =
              "the members of the document and of each sign-in are sorted by \
               key, each written `\"key\": value` and indented by two spaces \
               at each depth, and the text ends in one newline";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"local:b\":{\"tokenEndpoint\":\"https://issuer.example/token\",\"token\":\"a.b.c\",\"issuer\":\"https://issuer.example\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"refreshToken\":\"r\",\"email\":\"\\u00e9@example.org\"},\"codespace:o/r\":{\"tokenEndpoint\":\"https://issuer.example/token\",\"token\":\"a.b.c\",\"issuer\":\"https://issuer.example\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"refreshToken\":\"r\",\"email\":\"\\u00e9@example.org\"}}";
            written =
              Some
                "{\n\
                \  \"codespace:o/r\": {\n\
                \    \"email\": \"é@example.org\",\n\
                \    \"issuer\": \"https://issuer.example\",\n\
                \    \"obtainedAt\": \"2026-01-01T00:00:00Z\",\n\
                \    \"refreshToken\": \"r\",\n\
                \    \"token\": \"a.b.c\",\n\
                \    \"tokenEndpoint\": \"https://issuer.example/token\"\n\
                \  },\n\
                \  \"local:b\": {\n\
                \    \"email\": \"é@example.org\",\n\
                \    \"issuer\": \"https://issuer.example\",\n\
                \    \"obtainedAt\": \"2026-01-01T00:00:00Z\",\n\
                \    \"refreshToken\": \"r\",\n\
                \    \"token\": \"a.b.c\",\n\
                \    \"tokenEndpoint\": \"https://issuer.example/token\"\n\
                \  }\n\
                 }\n";
          };
          {
            why = "forgetting the only sign-in leaves the empty document";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"}}";
            written = Some "{}\n";
          };
          {
            why =
              "a stack held as JSON null is forgotten as any member is: it is \
               removed";
            read = "{\"local:gone\":null,\"later\":true}";
            written = Some "{\n  \"later\": true\n}\n";
          };
          {
            why =
              "a member that is not a sign-in, written by a later release, is \
               kept, its members sorted at every depth";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"z\":\"last\",\"a\":{\"y\":true,\"x\":[{\"b\":null,\"a\":\"first\"}]}}}";
            written =
              Some
                "{\n\
                \  \"later\": {\n\
                \    \"a\": {\n\
                \      \"x\": [\n\
                \        {\n\
                \          \"a\": \"first\",\n\
                \          \"b\": null\n\
                \        }\n\
                \      ],\n\
                \      \"y\": true\n\
                \    },\n\
                \    \"z\": \"last\"\n\
                \  }\n\
                 }\n";
          };
          {
            why =
              "a key is sorted as text, not as a number: \"10\" before \"9\"";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"9\":\"nine\",\"10\":\"ten\",\"Z\":\"upper\",\"a\":\"lower\"}}";
            written =
              Some
                "{\n\
                \  \"later\": {\n\
                \    \"10\": \"ten\",\n\
                \    \"9\": \"nine\",\n\
                \    \"Z\": \"upper\",\n\
                \    \"a\": \"lower\"\n\
                \  }\n\
                 }\n";
          };
          {
            why =
              "keys are sorted by UTF-16 code unit, as RFC 8785 sorts them: a \
               key past U+FFFF (U+1F600) before U+FF5E, which code point order \
               puts after it";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"\\uff5e\":\"fullwidth \
               tilde\",\"\\ud83d\\ude00\":\"astral\",\"\\u00e9\":\"latin\",\"z\":\"ascii\"}}";
            written =
              Some
                "{\n\
                \  \"later\": {\n\
                \    \"z\": \"ascii\",\n\
                \    \"é\": \"latin\",\n\
                \    \"😀\": \"astral\",\n\
                \    \"～\": \"fullwidth tilde\"\n\
                \  }\n\
                 }\n";
          };
          {
            why = "an empty object is written {} and an empty array []";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"object\":{},\"array\":[],\"nested\":[{}, \
               []]}}";
            written =
              Some
                "{\n\
                \  \"later\": {\n\
                \    \"array\": [],\n\
                \    \"nested\": [\n\
                \      {},\n\
                \      []\n\
                \    ],\n\
                \    \"object\": {}\n\
                \  }\n\
                 }\n";
          };
          {
            why =
              "a string escapes only \", \\ and the characters below U+0020, \
               as RFC 8785 escapes them: \\b, \\f, \\n, \\r and \\t by their \
               own escapes and the others as \\u00xx; /, <, >, &, U+007F, \
               U+2028 and every other character are written as they are";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"text\":\"<b>&\\/\\u00e9\\u2028\\u2029\\u007f\\u0000\\u001f\\n\\r\\t\\\"\\\\\\b\\f\",\"key \
               \\\"quoted\\\"\\n\":\"its key escaped as a string is\"}}";
            written =
              Some
                "{\n\
                \  \"later\": {\n\
                \    \"key \\\"quoted\\\"\\n\": \"its key escaped as a string \
                 is\",\n\
                \    \"text\": \
                 \"<b>&/é  \x7f\\u0000\\u001f\\n\\r\\t\\\"\\\\\\b\\f\"\n\
                \  }\n\
                 }\n";
          };
          {
            why =
              "each number is written by the number rule \
               (definitions/tables/json/number_cases.ml), whatever text it was \
               read as";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"numbers\":[3.0,-0,-0.0,1E2,0.50,1e21,1e-7,2.5e-5,123e-20,0.1]}}";
            written =
              Some
                "{\n\
                \  \"later\": {\n\
                \    \"numbers\": [\n\
                \      3,\n\
                \      0,\n\
                \      0,\n\
                \      100,\n\
                \      0.5,\n\
                \      1e+21,\n\
                \      1e-7,\n\
                \      0.000025,\n\
                \      1.23e-18,\n\
                \      0.1\n\
                \    ]\n\
                \  }\n\
                 }\n";
          };
          {
            why = "an integer past 2^53 is written as the double nearest it";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"count\":9007199254740993}}";
            written =
              Some
                "{\n  \"later\": {\n    \"count\": 9007199254740992\n  }\n}\n";
          };
          {
            why =
              "a number no double holds (1e400), which IEEE 754's rounding \
               takes past the greatest finite double, is no number any SDK can \
               hold (definitions/tables/json/number_cases.ml): the file is no \
               document";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"count\":1e400}}";
            written = None;
          };
          {
            why =
              "a number no double holds is no document wherever the file holds \
               it: -1e400 in an array of a member that is not a sign-in";
            read =
              "{\"local:gone\":{\"token\":\"g\",\"obtainedAt\":\"2026-01-01T00:00:00Z\",\"issuer\":\"https://issuer.example\",\"tokenEndpoint\":\"https://issuer.example/token\"},\"later\":{\"list\":[1,-1e400]}}";
            written = None;
          };
          {
            why = "a file that is not JSON is never written over";
            read = "{\"local:gone\": {\"token\": \"half a docu";
            written = None;
          };
          {
            why = "a JSON array is not the document";
            read = "[\"local:gone\"]";
            written = None;
          };
          {
            why = "JSON null is not the document";
            read = "null";
            written = None;
          };
          {
            why = "a JSON string is not the document";
            read = "\"local:gone\"";
            written = None;
          };
          {
            why = "an empty file is not the document";
            read = "";
            written = None;
          };
        ];
    }
