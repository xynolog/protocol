open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-acknowledged"
    ~about:
      "a held job commits a batch, citing itself and its attempt, and the \
       commit is established when the record acknowledges it and not before; \
       and what the worker says it used is sent with the batch and with the \
       end"
    (begins ()
    @ [
        commits ~also:[ used ] ();
        sends 1 ~also:[ used ];
        quiet 150;
        acknowledged 1;
        is_established;
      ]
    @ goes_on ~also:[ used ] ())
