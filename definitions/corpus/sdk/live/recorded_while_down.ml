open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "recorded-while-down"
    {
      about =
        "an event recorded while the stream is down, of a resource on which \
         nothing had happened since the client opened it, reaches the client \
         when the stream is open again: it resumes the scope from where the \
         gateway said it begins, asks again for what the event touches, and \
         shows it (B13)";
      source =
        "contract/CACHE-SEMANTICS.md B13; contract/TRANSPORT-HTTP.md § Event \
         id and resumption";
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
          Backend { backend = Down; with_ = None; turned_away = None };
          State { state = Reconnecting };
          Steps.annotations_are [ Steps.mark "highlighting" ];
          Steps.recorded "mark:added" 2;
          Backend { backend = Up; with_ = None; turned_away = None };
          State { state = Open };
          Steps.reads_annotations;
          Steps.shows "marks" (`List [ Steps.mark "highlighting" ]);
          Quiet { quiet = 300 };
        ];
    }
