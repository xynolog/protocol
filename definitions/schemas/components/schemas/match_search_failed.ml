open Xynolog_protocol_schema

let v =
  Author.component "MatchSearchFailed"
    (Author.schema
       ~description:
         "The payload of `match:search-failed`: a CommandError that names the \
          reference whose candidates could not be searched for."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Command_error.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "referenceId",
                   Author.schema
                     ~ref_:(Author.ref Annotation_id.v)
                     ~description:"The reference the search was asked for." ()
                 );
               ]
             ~required:[ "referenceId" ] ();
         ]
       ())
