open Xynolog_protocol_schema

let v =
  Author.component "JobStopRequested"
    (Author.schema
       ~description:
         "That somebody asked for a job to be stopped. Of a job that is held \
          it is a request: its holder ends it. The first that asked is kept."
       ~type_:[ Object ]
       ~properties:
         [
           ( "by",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:"The DID of whoever asked." () );
           ( "at",
             Author.schema ~description:"When, as an ISO 8601 timestamp."
               ~type_:[ String ] () );
         ]
       ~required:[ "by"; "at" ] ~additional_properties:(Boolean_schema false) ())
