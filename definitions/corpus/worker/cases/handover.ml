open Definitions_examples
open A_worker

let v =
  case "handover"
    ~about:
      "a stream that hands over to a new connection without closing has not \
       opened again: its client says nothing again of its workers, and none \
       claims"
    ~source:"Saying who works here, § Claiming"
    ~timing:[ ("lingerMs", 50) ]
    (starts ()
    @ [
        nothing_waits "c1";
        driven "subscribe-resource" [ ("resource", resource) ];
        subscribes ~scoped:[ (resource, "resourceScopedChannels") ] ();
        Xynolog_protocol.Corpus.Case.Stays { stays = Open };
        quiet 400;
      ])
