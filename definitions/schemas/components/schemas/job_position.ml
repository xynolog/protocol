open Xynolog_protocol_schema

let v =
  Author.component "JobPosition"
    (Author.schema
       ~description:
         "A place in the order jobs are listed in, just after one job: oldest \
          `metadata.created` first, and by id among equals. It stays where it \
          is whatever becomes of that job."
       ~type_:[ Object ]
       ~properties:
         [
           ( "created",
             Author.schema ~description:"The job's `metadata.created`."
               ~type_:[ String ] () );
           ( "id",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:"The job's `metadata.id`." () );
         ]
       ~required:[ "created"; "id" ]
       ~additional_properties:(Boolean_schema false) ())
