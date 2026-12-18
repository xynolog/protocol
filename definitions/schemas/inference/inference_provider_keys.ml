open Xynolog_protocol_schema

let v =
  Author.table_schema "inference" "provider-keys"
    (Author.schema
       ~description:
         "definitions/tables/inference/provider_keys.ml: which inference \
          providers take a key."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "providers",
             Author.schema
               ~description:
                 "Whether each provider takes a key, by its name \
                  (InferenceProvider): every provider, and no other. `always`: \
                  it takes one, and a client of it is not made without one. \
                  `where-set`: it takes one where whoever runs its server set \
                  one, and a client of it is made with one or without. \
                  `never`: it takes none, and a client of it is made without \
                  one."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~type_:[ String ]
                    ~enum:
                      [
                        String_literal "always";
                        String_literal "where-set";
                        String_literal "never";
                      ]
                    ())
               () );
         ]
       ~required:[ "$comment"; "providers" ]
       ~additional_properties:(Boolean_schema false) ())
