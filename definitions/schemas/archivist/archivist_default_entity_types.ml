open Xynolog_protocol_schema

let v =
  Author.table_schema "archivist" "default-entity-types"
    (Author.schema
       ~description:
         "definitions/tables/archivist/default_entity_types.ml: the entity \
          types an Archivist seeds, in the order it seeds them."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "entityTypes",
             Author.schema
               ~description:"The default entity types, in seed order."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Entity_type_added_payload.v
                         "/properties/entityType")
                    ())
               ~min_items:1 ~unique_items:true () );
         ]
       ~required:[ "$comment"; "entityTypes" ]
       ~additional_properties:(Boolean_schema false) ())
