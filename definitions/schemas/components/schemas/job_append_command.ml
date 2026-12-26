open Xynolog_protocol_schema

let v =
  Author.component "JobAppendCommand"
    (Author.schema
       ~description:
         "The dispatcher has the Archivist append one event of a job to the \
          log of the job's resource, and is told how the job stands by that \
          log. The event is appended only if the log has as many of the job's \
          events as the dispatcher knew when it decided. Without an event it \
          asks alone."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The dispatcher's service DID, injected by the /bus/emit \
                  gateway. Clients do not set this."
               () );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The job's resource, whose log has the job's events: for a \
                  job that makes a resource, the one it is made from."
               () );
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ( "after",
             Author.schema
               ~description:
                 "How many of the job's events the dispatcher knows of: those \
                  that this command appends, and the making of the job's \
                  resource, which counts as one."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ("event", Author.schema ~ref_:(Author.ref Job_append_event.v) ());
         ]
       ~required:[ "resourceId"; "jobId"; "after" ]
       ())
