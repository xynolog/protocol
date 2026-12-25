open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Principals_roles

let v =
  Author.table "principals" "roles" ~stamp
    {
      comment =
        "What an issuer stamps on a token for the gateway to read \
         (definitions/gateway/openapi.ml's bearerAuth): the claim that holds \
         an account's roles, each role the gateway reads there, and the claim \
         that marks an agent's account, with what it holds. The issuer the \
         launcher configures stamps them, and the gateway reads them. A role \
         is a capability, granted to people and agents alike; the kind says \
         which an account is. Every role an x-xynolog-limits `roles` member \
         names is one of these.";
      roles_claim = "roles";
      roles =
        [
          {
            role = "xynolog-service";
            docs =
              "Carried by the account of each of the knowledge base's own \
               services, and by no worker's: it marks a service's account.";
          };
          {
            role = "xynolog-worker";
            docs =
              "The one role a worker's account carries: it grants the right to \
               claim jobs, to say what becomes of them, and to answer for the \
               limits of the engines it does them with.";
          };
        ];
      kind_claim = "kind";
      agent_kind = "agent";
    }
