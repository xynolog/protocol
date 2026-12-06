open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerActiveJob"
    (Author.schema
       ~description:
         "The job an engine holds: which it is, of what type, and since when."
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("type", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "since",
             Author.schema ~description:"When it was handed the job."
               ~type_:[ String ] ~format:Date_time () );
         ]
       ~required:[ "jobId"; "type"; "since" ]
       ~additional_properties:(Boolean_schema false) ())
