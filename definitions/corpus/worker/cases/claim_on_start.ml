open Definitions_examples
open A_worker

let v =
  case "claim-on-start"
    ~about:
      "a worker's stream names the replies it waits for and the announcements \
       it reads; once the stream is open its client says which workers it \
       runs, by an id each and with what each takes, and once that is answered \
       the worker claims, and holds the job it is given, in the attempt that \
       job names"
    ~source:"The stream, § Saying who works here, § Claiming, § The claimed job"
    (let accepts =
       [
         highlights;
         `Assoc
           [
             ("jobType", `String "yield");
             ("params", `Assoc [ ("yields", `String "resource") ]);
           ];
       ]
     in
     let job = held 1 ~revision:4 ~retries:1 in
     starts ~accepts () @ takes "c1" job @ [ quiet 200 ])
