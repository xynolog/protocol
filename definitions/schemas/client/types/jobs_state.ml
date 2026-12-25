open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobsState"
    (Author.schema ~title:"JobsState"
       ~description:
         "The jobs of a knowledge base, or of one of its resources, as a \
          client that follows them all knows them: every job the queue has, \
          the open ones and each that ended, for as long as the queue keeps \
          it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobs",
             Author.schema
               ~description:
                 "The jobs, whoever asked for them: oldest `metadata.created` \
                  first, and by id among equals."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Job.v) ())
               () );
           ( "isListed",
             Author.schema
               ~description:
                 "Whether the jobs have been listed yet. Until they have, \
                  `jobs` holds only what the client has learned of so far, and \
                  says nothing of the rest. True once a first listing is \
                  whole, and from then on."
               ~type_:[ Boolean ] () );
           ( "failure",
             Author.schema
               ~description:
                 "Why the client last failed to list the jobs: the SDK's own \
                  error. `jobs` may be out of date meanwhile. Absent once a \
                  listing is whole."
               ~sdk_error:() () );
         ]
       ~required:[ "jobs"; "isListed" ]
       ~additional_properties:(Boolean_schema false) ())
