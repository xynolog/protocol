open Xynolog_protocol_schema

let v =
  Author.component "GatherResourceFailed"
    (Author.schema
       ~description:
         "The payload of `gather:resource-failed`: a CommandError that names \
          the resource whose context could not be gathered."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Command_error.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "resourceId",
                   Author.schema ~ref_:(Author.ref Resource_id.v)
                     ~description:"The resource the gather was asked for." () );
               ]
             ~required:[ "resourceId" ] ();
         ]
       ())
