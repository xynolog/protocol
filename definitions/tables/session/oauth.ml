open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Session_oauth

let v =
  Author.table "session" "oauth" ~stamp
    {
      comment =
        "AUTHORITY for how a Xynolog client presents itself to the issuer a \
         knowledge base trusts. The realm registers these clients (the \
         launcher writes the registration), and every SDK and the launcher \
         sign in as them: a client id restated in each language is a sign-in \
         that fails in one of them the day the registration changes.";
      clients =
        [
          {
            name = "browser";
            id = "xynolog-browser";
            docs =
              "An application a person uses: the authorization-code grant with \
               PKCE (RFC 7636), at a redirect address the registration lists.";
          };
          {
            name = "script";
            id = "xynolog-cli";
            docs =
              "A process with no browser of its own, and the launcher: the \
               device authorization grant (RFC 8628).";
          };
        ];
      scopes =
        {
          value = "openid email profile offline_access";
          docs =
            "What every sign-in asks for. `offline_access` asks for a refresh \
             token that outlives the issuer's own browser session: a session \
             with a knowledge base is renewed for weeks, not minutes.";
        };
    }
