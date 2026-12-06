open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Embedding_requests

let v =
  Author.table "embedding" "requests" ~stamp
    {
      comment =
        "AUTHORITY for how a service asks its embedding provider for vectors \
         (SMELTER.md § The embedding provider), as `xynolog-vectors` asks for \
         every service that embeds. `providers` states, for each kind of \
         provider, how many texts a request carries and how many requests are \
         made of it at once. `requestSeconds` is each request's own time. \
         `busy` is which statuses say a provider is busy, and how long a \
         request for documents waits before each asking again. `startAgain` is \
         how many times a starting service asks again a provider that is still \
         fetching its model, or still starting.";
      providers =
        [
          ("ollama", { texts_per_request = 128; at_once = 1 });
          ("voyage", { texts_per_request = 128; at_once = 4 });
        ];
      request_seconds = 15;
      busy = { statuses = [ 429; 503 ]; again_after_seconds = [ 1; 2; 4 ] };
      start_again = 12;
    }
