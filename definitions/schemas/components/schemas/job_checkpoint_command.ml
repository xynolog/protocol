open Xynolog_protocol_schema

let v =
  Author.component "JobCheckpointCommand"
    (Author.schema
       ~description:
         "The holder of a job says what of it is done for good, so that a \
          later attempt goes on from there. It is taken from the holder alone, \
          for the attempt that is open, and is not answered."
       ~type_:[ Object ]
       ~properties:
         ([
            ( "_userId",
              Author.schema ~ref_:(Author.ref User_id.v)
                ~description:
                  "The emitter's verified DID, injected by the gateway. \
                   Clients do not set this."
                () );
            ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
            Job_attempt.member "The sender's attempt.";
          ]
         @ Unit_cursor.checkpoint)
       ~required:[ "jobId"; "attempt"; "completedUnits" ]
       ~additional_properties:(Boolean_schema false) ())
