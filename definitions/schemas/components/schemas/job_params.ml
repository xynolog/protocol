open Xynolog_protocol_schema

let v =
  Author.component "JobParams"
    (Author.schema
       ~description:
         "A job's parameters, as everybody is told them: those of its \
          JobDescription, but for the `context` a job makes a resource from, \
          which its holder alone is given; and what the dispatcher adds. It \
          adds `resourceId`, the resource the job is about: the one the \
          description names, or, for a job that yields a resource, the one its \
          context focuses on. For a `yield` job whose context focuses on an \
          annotation it adds `annotationId`, that annotation's id. For a \
          tagging job it adds `schema`, the tag schema its `schemaId` names, \
          so that whoever holds the job needs no registry. Nothing else the \
          asker sent is changed or removed."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "The annotation a `yield` job's context focuses on: the \
                  reference the resource is generated for. Absent when the \
                  context focuses on a resource, and from every job that has \
                  no context."
               () );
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
