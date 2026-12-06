open Xynolog_protocol_schema

let v =
  Author.component "LinkingJobParams"
    (Author.schema
       ~description:
         "What a linking job takes: mentions of the named entity types are \
          marked as references, each unresolved until it is bound to a \
          resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "motivation",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "linking" ]
               () );
           ( "entityTypes",
             Author.schema
               ~description:
                 "The entity types to find mentions of. Each is one the \
                  knowledge base registers."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               ~min_items:1 () );
           ( "includeDescriptiveReferences",
             Author.schema
               ~description:
                 "Whether a description that stands for an entity (\"the wily \
                  hero\") counts as a mention of it, beside its name."
               ~type_:[ Boolean ] () );
           ( "language",
             Author.schema
               ~description:
                 "The language the annotations' own text is written in. BCP 47."
               ~type_:[ String ] () );
           ( "sourceLanguage",
             Author.schema
               ~description:"The language of the resource being read. BCP 47."
               ~type_:[ String ] () );
         ]
       ~required:[ "motivation"; "entityTypes" ]
       ~additional_properties:(Boolean_schema false) ())
