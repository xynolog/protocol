open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_places

let v =
  Author.table "librarian" "places" ~stamp
    {
      comment =
        "How much a Librarian takes on at once (LIBRARIAN.md § Order). Each \
         channel of `requests` has places of its own: `atOnce` of its requests \
         are answered at once, at most, and `waiting` more wait, at most, for \
         one of those to end. A gather that waits for an earlier gather of the \
         same resource is one of the waiting. A request that arrives while as \
         many wait is not taken: it is answered at once on its failure \
         channel, with the row `busy` of \
         definitions/tables/librarian/messages.ml's `failures`. `requests` is \
         every request a Librarian answers but the two that ask for limits, \
         which read no store and make no generation.";
      requests =
        [
          "match:search-requested";
          "match:resources-requested";
          "gather:requested";
          "gather:resource-requested";
          "gather:summary-requested";
          "gather:referenced-by-requested";
        ];
      at_once = 8;
      waiting = 64;
    }
