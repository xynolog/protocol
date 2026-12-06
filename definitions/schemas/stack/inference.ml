open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Inference"
    (Author.schema ~title:"Inference"
       ~description:
         "The engines a machine uses for a knowledge base: the providers it \
          reaches, and the provider and model each job and each Librarian \
          actor is done with. A knowledge base's repository may carry several, \
          one for each provider, and a machine chooses one."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Stack_api_version.v) () );
           ( "kind",
             Author.schema ~type_:[ String ] ~const:(String_literal "Inference")
               () );
           ("metadata", Author.schema ~ref_:(Author.ref Metadata.v) ());
           ( "spec",
             Author.schema
               ~description:
                 "The providers, and the engine for each job and each \
                  Librarian actor."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "providers",
                     Author.schema
                       ~description:
                         "Each provider an engine names, and how it is reached."
                       ~type_:[ Object ]
                       ~additional_properties:
                         (Author.schema ~ref_:(Author.ref Provider.v) ())
                       ~property_names:
                         (Author.schema
                            ~ref_:(Author.ref Inference_provider.v)
                            ())
                       ~min_properties:1 () );
                   ( "engines",
                     Author.schema
                       ~ref_:(Author.ref Archivist_engines.v)
                       ~description:
                         "The engine each job is done with when software does \
                          it, and the engine each Librarian actor asks."
                       () );
                 ]
               ~required:[ "providers"; "engines" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
