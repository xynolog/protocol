open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "recorded-before-the-scope"
    {
      about =
        "an event recorded after a resource's first answer and before any \
         stream carries the resource's scope reaches the client all the same: \
         it asks again, once, and shows what the event changed (B13)";
      source =
        "contract/CACHE-SEMANTICS.md B13; contract/TRANSPORT-HTTP.md § Event \
         id and resumption";
      planes = None;
      tier = Some Fleet;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [ ("before", Steps.named "one"); ("after", Steps.named "two") ];
            };
          Steps.listens [ "browse:resource-requested" ];
          Steps.recorded "yield:created" 1;
          Steps.opened;
          State { state = Open };
          Steps.stream_waits;
          Steps.observes "resource" "a";
          Steps.asks_for_resource "first";
          Steps.resource_is ~correlation:"first" "before";
          Steps.shows "a" (Steps.variable "before");
          Steps.recorded ~live:true "yield:representation-added" 2;
          Steps.stream_comes;
          Steps.carries [ "r1" ];
          Steps.asks_for_resource "told";
          Steps.resource_is ~sequence:2 ~correlation:"told" "after";
          Steps.shows "a" (Steps.variable "after");
          Quiet { quiet = 300 };
        ];
    }
