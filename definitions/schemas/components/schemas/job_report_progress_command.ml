open Xynolog_protocol_schema

let v =
  Author.component "JobReportProgressCommand"
    (Author.schema
       ~description:
         "The holder of a job says how far they are. It is taken from the \
          holder alone, for the attempt that is open, and is not answered."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The emitter's verified DID, injected by the gateway. Clients \
                  do not set this."
               () );
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           Job_attempt.member "The sender's attempt.";
           ("progress", Author.schema ~ref_:(Author.ref Job_progress.v) ());
         ]
       ~required:[ "jobId"; "attempt"; "progress" ]
       ~additional_properties:(Boolean_schema false) ())
