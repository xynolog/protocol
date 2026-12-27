open Definitions_examples
open A_worker

let v =
  case "job-trace-traceless"
    ~about:
      "a job whose reply carried no trace has a trace of its own all the same: \
       every message it sends, the end the SDK says for params that are not \
       its job type's among them, is sent in one trace, which is no claim's \
       and no other job's"
    ~source:"Traces" ~telemetry:Recorded
    (let untitled =
       held 1 ~verb:Yield ~revision:2
         ~asked:
           [
             ("yields", `String "resource");
             ("storageUri", `String "file://generated/one.md");
           ]
     in
     let second = held 2 ~resource:(variable "r2") ~revision:2 in
     starts ()
     @ [
         given ~traced:false "c1" ~context:A_resource.context untitled;
         says "s1" untitled Failed
           [
             ( "error",
               `String
                 "the params of a `yield` job are not `GenerationJobParams`'s: \
                  it has no `title`" );
             ("failureClass", `String "deterministic");
           ];
         is_ended "s1" (failed 1 ~revision:3 ~retries:0);
         claims "c2";
       ]
     @ takes ~traced:false "c2" second
     @ reports second 40
     @ completes second ~settle:"s2"
         ~after:(done_ 2 ~resource:(variable "r2") ~revision:3)
         ~next:"c3"
     @ [ nothing_waits "c3"; quiet 200 ])
