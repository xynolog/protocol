open Definitions_examples
open A_worker

let v =
  case "text-job"
    ~about:
      "a job for a resource's anchored text is taken by the media type it is \
       read from, and completes with what became of the text"
    ~source:"The attempt"
    (let checksum = String.make 64 'c' in
     let asked =
       [
         ("yields", `String "anchored-text");
         ("mediaType", `String "application/pdf");
         ("contentChecksum", `String checksum);
       ]
     in
     let job = held 1 ~verb:Yield ~asked ~revision:2 in
     let result = ("result", `Assoc [ ("anchoredText", `String "added") ]) in
     starts
       ~accepts:
         [
           `Assoc
             [
               ("jobType", `String "yield");
               ( "params",
                 `Assoc
                   [
                     ("yields", `String "anchored-text");
                     ("mediaType", `String "application/pdf");
                   ] );
             ];
         ]
       ()
     @ takes "c1" job @ reports job 40
     @ finishes job Completed [ result ]
         ~after:
           (done_ 1 ~verb:Yield ~asked ~revision:4
              ~says:
                [
                  ("made", `Assoc [ ("anchoredText", `String checksum) ]);
                  result;
                ])
         ~next:"c2"
     @ [ nothing_waits "c2"; quiet 200 ])
