open Xynolog_protocol_schema

let v =
  Author.component "GatherFailed"
    (Author.schema
       ~description:
         "The payload of `gather:failed`: a CommandError that names the \
          annotation whose context could not be gathered."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Command_error.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "annotationId",
                   Author.schema
                     ~ref_:(Author.ref Annotation_id.v)
                     ~description:"The annotation the gather was asked for." ()
                 );
               ]
             ~required:[ "annotationId" ] ();
         ]
       ())
