open Definitions_examples
open A_worker

let v =
  case "malformed-params"
    ~about:
      "a claimed job whose params are not its job type's is never run: the \
       worker ends it at once as failed, deterministic, with the params' first \
       fault, and goes on claiming"
    ~source:"The claimed job"
    (let title =
       [
         ("yields", `String "resource");
         ("storageUri", `String "file://generated/one.md");
       ]
     in
     let untitled = held 1 ~verb:Yield ~asked:title ~revision:2 in
     let wordy =
       held 2 ~retries:1 ~revision:4
         ~asked:
           [
             ("motivation", `String "highlighting"); ("density", `String "many");
           ]
     in
     let wrong error =
       [ ("error", `String error); ("failureClass", `String "deterministic") ]
     in
     starts ()
     @ [
         given "c1" ~context:A_resource.context untitled;
         says "s1" untitled Failed
           (wrong
              "the params of a `yield` job are not `GenerationJobParams`'s: it \
               has no `title`");
         is_ended "s1" (failed 1 ~revision:3 ~retries:0);
         claims "c2";
         given "c2" wordy;
         says "s2" wordy Failed
           (wrong
              "the params of a `mark` job are not `MarkJobParams`'s: its \
               `density` is malformed");
         is_ended "s2" (failed 2 ~revision:5);
       ]
     @ finds_nothing "c3"
     @ [ quiet 200 ])
