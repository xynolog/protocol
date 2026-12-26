open Xynolog_protocol_schema

let v =
  Author.component "MarkCommitCommand"
    (Author.schema
       ~description:
         "Bus command to persist a detection unit's annotations as one \
          acknowledged batch. It is answered only after every annotation is in \
          the event log, so a worker can gate unit completion on durability \
          rather than on emission. The batch is the unit: a partial commit is \
          reported as a failure, and the worker retries the whole unit, which \
          is safe because annotation ids are deterministic: content-addressed, \
          so re-emitting one is a no-op."
       ~type_:[ Object ]
       ~properties:
         ([
            ( "_userId",
              Author.schema ~ref_:(Author.ref User_id.v)
                ~description:
                  "Authenticated user's DID, injected by the /bus/emit \
                   gateway. Clients do not set this."
                () );
            Instrument.on_command;
          ]
         @ Job_attempt.cited
             "The job this batch is written for. The knowledge base takes it \
              from the job's holder alone, and records whoever the job is for \
              as who asked for these annotations. Absent when the sender \
              writes on their own account."
         @ [
             ( "resourceId",
               Author.schema ~ref_:(Author.ref Resource_id.v)
                 ~description:"Resource every annotation in this batch targets."
                 () );
             ( "annotations",
               Author.schema
                 ~description:
                   "The unit's annotations, already built with deterministic \
                    ids. Re-committing an identical batch is a no-op rather \
                    than a duplicate."
                 ~type_:[ Array ]
                 ~items:(Author.schema ~ref_:(Author.ref Annotation.v) ())
                 () );
           ])
       ~required:[ "resourceId"; "annotations" ]
       ())
