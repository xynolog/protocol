open Xynolog_protocol_schema

let v =
  Author.component "JobParams"
    (Author.schema
       ~description:
         "A job's parameters as the Dispatcher holds them: the `params` of its \
          `job:create`, and what the Dispatcher adds. It adds `resourceId`, \
          the resource the job is about: a `mark` job's own, and for a `yield` \
          job the one its context focuses on. For a tagging job it adds \
          `schema`, the tag schema its `schemaId` names, so that whoever holds \
          the job needs no registry. Nothing the caller sent is changed or \
          removed."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "schema",
             Author.schema ~ref_:(Author.ref Tag_schema.v)
               ~description:
                 "The tag schema a tagging job's `schemaId` names, as the \
                  knowledge base registered it when the job was created. On a \
                  tagging job, and on no other."
               () );
         ]
       ~required:[ "resourceId" ] ~additional_properties:(Boolean_schema true)
       ())
