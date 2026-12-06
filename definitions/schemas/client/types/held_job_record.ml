open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "HeldJobRecord"
    (Author.schema ~title:"HeldJobRecord"
       ~description:
         "The job a worker holds, as its claim hands it: read from the \
          `JobRunning` that `job:claimed` carries, its metadata's id, type, \
          units, cursors and retries, and its params with the resource they \
          name. A unit the job has not reached is no member of \
          `completedUnits` and no key of `unitCursors`."
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ("params", Author.schema ~ref_:(Author.ref Job_params.v) ());
           ( "completedUnits",
             Author.schema
               ~ref_:(Author.ref_at Job_metadata.v "/properties/completedUnits")
               () );
           ( "unitCursors",
             Author.schema
               ~ref_:(Author.ref_at Job_metadata.v "/properties/unitCursors")
               () );
           ( "retryCount",
             Author.schema
               ~ref_:(Author.ref_at Job_metadata.v "/properties/retryCount")
               () );
           ( "maxRetries",
             Author.schema
               ~ref_:(Author.ref_at Job_metadata.v "/properties/maxRetries")
               () );
         ]
       ~required:
         [
           "jobId";
           "jobType";
           "resourceId";
           "params";
           "completedUnits";
           "unitCursors";
           "retryCount";
           "maxRetries";
         ]
       ~additional_properties:(Boolean_schema false) ())
