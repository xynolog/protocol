open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobsState"
    (Author.schema ~title:"JobsState"
       ~description:
         "The jobs of a knowledge base, or of one of its resources, as a \
          client that follows them all knows them: every open one, and those \
          whose end it learned of within `endedJobKeptMs`."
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
                 "Whether the open jobs have been listed yet. Until they have, \
                  `jobs` holds only those announced since, and says nothing of \
                  the rest. True once a first listing is whole, and from then \
                  on."
               ~type_:[ Boolean ] () );
           ( "failure",
             Author.schema
               ~description:
                 "Why the client last failed to learn how the jobs stand, from \
                  the list of the open ones or from the status of one: the \
                  SDK's own error. `jobs` may be out of date meanwhile. Absent \
                  once the client has asked for all of it without a failure."
               ~sdk_error:() () );
         ]
       ~required:[ "jobs"; "isListed" ]
       ~additional_properties:(Boolean_schema false) ())
