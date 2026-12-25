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
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ( "_roles",
             Author.schema
               ~description:
                 "The emitter's capabilities (the token's `roles`), injected \
                  by the /bus/emit gateway. Clients do not set this. An \
                  emitter carrying the worker role must cite the job this \
                  batch fulfils in `jobId`; the Stower refuses the batch \
                  otherwise."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           Instrument.on_command;
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job this batch fulfils. Required when the emitter \
                  carries the worker role; absent for self-initiated work (a \
                  person, or an agent acting on its own). The knowledge base \
                  derives who requested these annotations from the cited job's \
                  own events — the emitter never says who the work was for."
               () );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"Resource every annotation in this batch targets."
               () );
           ( "annotations",
             Author.schema
               ~description:
                 "The unit's annotations, already built with deterministic \
                  ids. Re-committing an identical batch is a no-op rather than \
                  a duplicate."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Annotation.v) ())
               () );
         ]
       ~required:[ "resourceId"; "annotations" ]
       ())
