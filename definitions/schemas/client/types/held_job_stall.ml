open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "HeldJobStall"
    (Author.schema ~title:"HeldJobStall"
       ~description:
         "A held job that showed no activity for `heldJobStallMs` \
          (contract/WORKER-CONTRACT.md V2): what a worker's claims say on \
          `stalled`. What its host does then is the host's."
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "heldSince",
             Author.schema ~description:"When the worker was handed the job."
               ~type_:[ String ] ~format:Date_time () );
           ( "lastActivityAt",
             Author.schema
               ~description:
                 "When the job last showed activity: its claim, a progress \
                  report, a checkpoint or a commit."
               ~type_:[ String ] ~format:Date_time () );
           ( "silentForMs",
             Author.schema
               ~description:"How long it has shown none, in milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "thresholdMs",
             Author.schema
               ~description:
                 "The `heldJobStallMs` it was held to, in milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:
         [
           "jobId";
           "jobType";
           "heldSince";
           "lastActivityAt";
           "silentForMs";
           "thresholdMs";
         ]
       ~additional_properties:(Boolean_schema false) ())
