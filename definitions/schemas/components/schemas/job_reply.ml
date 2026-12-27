open Xynolog_protocol_schema

let accepted =
  ( "accepted",
    Author.schema
      ~description:
        "Whether what was asked is so now, by this request or already. If it \
         is not, the job beside it says why."
      ~type_:[ Boolean ] () )

let job =
  ( "job",
    Author.schema ~ref_:(Author.ref Job.v) ~description:"The job as it stands."
      () )

let v =
  Author.component "JobReply"
    (Author.schema
       ~description:
         "The answer to whoever ended their attempt at a job, or asked for a \
          job to be stopped. Of an end, `accepted` says that the attempt is \
          over as its holder said: done, failed or let go. Of a stop, that it \
          is asked for, or that the job is cancelled."
       ~type_:[ Object ] ~properties:[ accepted; job ]
       ~required:[ "accepted"; "job" ]
       ~additional_properties:(Boolean_schema false) ())
