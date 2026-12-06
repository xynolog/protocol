open Xynolog_protocol_schema

let v =
  Author.component "TagSchema"
    (Author.schema
       ~description:
         "A structural-analysis schema (e.g. legal-irac, scientific-imrad, \
          argument-toulmin). Defines a methodology framework as an id, name, \
          description, domain hint, and an ordered list of categories. KBs and \
          their skills register schemas with the runtime registry via \
          `frame.addTagSchema(...)` at session start."
       ~type_:[ Object ]
       ~properties:
         [
           ("id", Author.schema ~type_:[ String ] ());
           ("name", Author.schema ~type_:[ String ] ());
           ("description", Author.schema ~type_:[ String ] ());
           ( "domain",
             Author.schema
               ~description:
                 "Free-form domain hint (e.g. 'legal', 'scientific', \
                  'general'). Used in the LLM prompt to tune the model's \
                  analysis voice. KB authors choose."
               ~type_:[ String ] () );
           ( "tags",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Tag_category.v) ())
               () );
         ]
       ~required:[ "id"; "name"; "description"; "domain"; "tags" ]
       ())
