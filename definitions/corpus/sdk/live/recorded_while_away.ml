open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "recorded-while-away"
    {
      about =
        "an event recorded of a resource that nobody observes any more, and on \
         which nothing had happened while somebody did, reaches whoever \
         observes it next: they are given what the client had at once, and \
         what the event changed as soon as the stream carries the scope again \
         (B13)";
      source =
        "contract/CACHE-SEMANTICS.md B13; contract/TRANSPORT-CONTRACT.md § \
         Scopes";
      planes = None;
      tier = Some Fleet;
      telemetry = None;
      steps =
        [
          Steps.annotations_are [];
          Steps.recorded "yield:created" 1;
          Steps.opened;
          State { state = Open };
          Steps.stream_waits;
          Steps.observes "annotations" "marks";
          Steps.reads_annotations;
          Steps.shows "marks" (`List []);
          Steps.stream_comes;
          Steps.carries [ "r1" ];
          Steps.reads_annotations;
          Leave { leave = "marks" };
          Steps.carries [];
          Steps.annotations_are [ Steps.mark "highlighting" ];
          Steps.recorded ~live:true "mark:added" 2;
          Steps.stream_waits;
          Steps.observes "annotations" "again";
          Steps.shows "again" (`List []);
          Steps.stream_comes;
          Steps.carries [ "r1" ];
          Steps.reads_annotations;
          Steps.shows "again" (`List [ Steps.mark "highlighting" ]);
          Quiet { quiet = 300 };
        ];
    }
