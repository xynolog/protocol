open Xynolog_protocol_schema

let v =
  Author.component "JobLastAttempt"
    (Author.schema
       ~description:
         "The last time a job was taken that is over: why the job waits again, \
          or is being done again. It was given back, or it failed and is to be \
          tried once more, and then `error` says why."
       ~type_:[ Object ]
       ~properties:
         [
           Job_attempt.member "Which it was.";
           ( "holder",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:"The DID of whoever held the job in it." () );
           ( "endedAt",
             Author.schema
               ~description:"When it ended, as an ISO 8601 timestamp."
               ~type_:[ String ] () );
           ( "error",
             Author.schema ~ref_:(Author.ref Job_error.v)
               ~description:
                 "What went wrong. Absent when the job was given back."
               () );
           ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
         ]
       ~required:[ "attempt"; "holder"; "endedAt" ]
       ~additional_properties:(Boolean_schema false) ())
