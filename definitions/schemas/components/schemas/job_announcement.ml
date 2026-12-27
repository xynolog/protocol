open Xynolog_protocol_schema

let v =
  Author.component "JobAnnouncement"
    (Author.schema
       ~description:
         "How a job stands, which the dispatcher tells every client each time \
          it has written a change of one: asked for, taken, its progress \
          recorded, asked to stop, waiting again, or ended; when a job that \
          waits may be claimed that was passed over; and when the queue lets \
          go of one. It says what a status would. One may be said more than \
          once, and two that carry a job may arrive in either order: the one \
          whose job has the higher `metadata.revision` is the later. That the \
          queue has let go of a job is the last said of it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The dispatcher's service DID, injected by the /bus/emit \
                  gateway. Clients do not set this."
               () );
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:"The job's id, its `metadata.id`." () );
           ( "job",
             Author.schema ~ref_:(Author.ref Job.v)
               ~description:
                 "The job. Absent: the queue has let go of it, or never had \
                  one of this id, and has it no longer."
               () );
         ]
       ~required:[ "jobId" ] ())
