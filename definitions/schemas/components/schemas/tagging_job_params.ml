open Xynolog_protocol_schema

let v =
  Author.component "TaggingJobParams"
    (Author.schema
       ~description:
         "What a tagging job takes: passages of the resource are marked with \
          categories of one tag schema."
       ~type_:[ Object ]
       ~properties:
         [
           ( "motivation",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "tagging" ]
               () );
           ( "schemaId",
             Author.schema
               ~description:
                 "The tag schema to tag by. It is one the knowledge base \
                  registers."
               ~type_:[ String ] ~min_length:1 () );
           ( "categories",
             Author.schema
               ~description:"The categories of that schema to tag with."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               ~min_items:1 () );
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
       ~required:[ "motivation"; "schemaId"; "categories" ]
       ~additional_properties:(Boolean_schema false) ())
