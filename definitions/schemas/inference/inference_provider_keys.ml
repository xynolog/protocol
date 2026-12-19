open Xynolog_protocol_schema

let v =
  Author.table_schema "inference" "provider-keys"
    (Author.schema
       ~description:
         "definitions/tables/inference/provider_keys.ml: which inference \
          providers take a key, and what each is called."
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
                 "Each provider, by its name (InferenceProvider): every \
                  provider, and no other."
               ~type_:[ Object ]
               ~property_names:
                 (Author.schema ~ref_:(Author.ref Inference_provider.v) ())
               ~additional_properties:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "key",
                          Author.schema
                            ~description:
                              "Whether it takes a key. `always`: it takes one, \
                               and a client of it is not made without one. \
                               `where-set`: it takes one where whoever runs \
                               its server set one, and a client of it is made \
                               with one or without. `never`: it takes none, \
                               and a client of it is made without one."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "always";
                                String_literal "where-set";
                                String_literal "never";
                              ]
                            () );
                        ( "called",
                          Author.schema
                            ~description:
                              "What the provider is called where a service's \
                               words name it, as its makers write its name: no \
                               two providers are called one name."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "key"; "called" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "$comment"; "providers" ]
       ~additional_properties:(Boolean_schema false) ())
