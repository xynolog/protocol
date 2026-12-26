open Xynolog_protocol_schema

(* What a job says of an attempt at it: the one that is open, or, once the job
   has ended, the last. *)
let attempted =
  [
    Job_attempt.member "Which it is.";
    ( "holder",
      Author.schema ~ref_:(Author.ref User_id.v)
        ~description:"The DID of whoever took the job." () );
    ( "startedAt",
      Author.schema ~description:"When they took it, as an ISO 8601 timestamp."
        ~type_:[ String ] () );
    ("progress", Author.schema ~ref_:(Author.ref Job_stored_progress.v) ());
  ]

let names = List.map fst attempted

(* What ties them where a job may have ended with nobody having taken it: all of
   them are stated, or none is. *)
let attempted_or_not =
  [
    Author.schema ~required:names ();
    Author.schema
      ~not_:
        (Author.schema
           ~any_of:
             (List.map (fun name -> Author.schema ~required:[ name ] ()) names)
           ())
      ();
  ]

let cancel_requested =
  ("cancelRequested", Author.schema ~ref_:(Author.ref Job_stop_requested.v) ())

let v =
  Author.component "JobRunning"
    (Author.schema
       ~description:
         "A job that somebody holds. It is theirs until they say how it ended \
          or give it back, however long that is."
       ~type_:[ Object ]
       ~properties:
         (Job_pending.in_state "running"
         @ attempted
         @ [
             ( "heardAt",
               Author.schema
                 ~description:
                   "When the dispatcher last heard of the work from the \
                    holder: a report, a checkpoint, or their taking it. As an \
                    ISO 8601 timestamp. Nothing goes by it: it is for whoever \
                    looks at the job."
                 ~type_:[ String ] () );
             ( "worker",
               Author.schema
                 ~ref_:(Author.ref Job_worker_id.v)
                 ~description:
                   "Which of the holder's workers claimed it. Absent when the \
                    holder took it by its id."
                 () );
             cancel_requested;
             Job_pending.last_attempt;
           ])
       ~required:([ "status"; "metadata"; "params" ] @ names @ [ "heardAt" ])
       ~additional_properties:(Boolean_schema false) ())
