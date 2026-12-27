open Xynolog_protocol_schema

(* What each event of a job says of the job, beside what happened. *)
let of_the_job =
  [
    ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
    ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
    Job_yield.beside_job_type;
    ( "annotationId",
      Author.schema
        ~ref_:(Author.ref Annotation_id.v)
        ~description:
          "The annotation the job is about: that of a `yield` job whose \
           context is focused on one. Absent for any other."
        () );
    Instrument.member
      "What whoever sent the request this event records did that with, each \
       thing by its name: their own word, which nothing checks. It stands here \
       because the event's own `userId` is the dispatcher's. Absent when they \
       said nothing.";
  ]

let holder description =
  ("holder", Author.schema ~ref_:(Author.ref User_id.v) ~description ())

let for_whom =
  [
    ( "requester",
      Author.schema ~ref_:(Author.ref User_id.v) ~description:Job_rule.requester
        () );
    Job_rule.beside_requester;
  ]

let asked_of =
  ( "askedOf",
    Author.schema ~ref_:(Author.ref User_id.v)
      ~description:
        "The DID of the one principal the job was asked of by name. Absent, \
         anybody could take it."
      () )

let cancel_requested_by =
  ( "cancelRequestedBy",
    Author.schema ~ref_:(Author.ref User_id.v)
      ~description:"The DID of whoever asked for the stop." () )

let v =
  Author.component "JobAssignedPayload"
    (Author.schema
       ~description:
         "Payload for job:assigned: somebody took the job, by its id or by a \
          claim, and holds it from here until an event says that this attempt \
          is over. A write that cites the job is taken from its holder alone, \
          and is attributed to its requester, by this event."
       ~type_:[ Object ]
       ~properties:
         (of_the_job
         @ [
             Job_attempt.member "The attempt that begins here.";
             holder "The DID of whoever took the job.";
           ]
         @ for_whom @ [ asked_of ])
       ~required:[ "jobId"; "jobType"; "attempt"; "holder"; "requester" ]
       ~one_of:Job_yield.of_a_yield_job ())
