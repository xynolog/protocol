open Xynolog_protocol_schema

let v =
  Author.component "TagCategory"
    (Author.schema
       ~description:
         "A single category within a tag schema (e.g. 'Issue' in IRAC, \
          'distinguished' in legal-citation-treatment). Each category carries \
          methodology-bound semantics: a name, a description, and examples \
          used in the LLM prompt."
       ~type_:[ Object ]
       ~properties:
         [
           ("name", Author.schema ~type_:[ String ] ());
           ("description", Author.schema ~type_:[ String ] ());
           ( "examples",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "name"; "description"; "examples" ]
       ())
