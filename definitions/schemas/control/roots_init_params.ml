open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RootsInitParams"
    (Author.schema ~title:"RootsInitParams"
       ~description:
         "roots.init's params: the local directory, permanent identity, and \
          optional configuration inputs xynolog init takes."
       ~type_:[ Object ]
       ~properties:
         [
           ("apiVersion", Author.schema ~ref_:(Author.ref Api_version.v) ());
           ( "path",
             Author.schema
               ~description:
                 "Existing local directory in which to create the knowledge \
                  base."
               ~type_:[ String ] ~min_length:1 () );
           ( "domain",
             Author.schema
               ~description:
                 "The permanent did:web domain, in colon-path form, such as \
                  owner.github.io:repo, spelled as its DID spells it \
                  (definitions/schemas/components/schemas/kb_did.ml)."
               ~type_:[ String ] ~pattern:Kb_did.domain () );
           ( "name",
             Author.schema
               ~description:"Project name. Absent: the directory basename."
               ~type_:[ String ] ~min_length:1 () );
           ( "siteName",
             Author.schema
               ~description:
                 "Human-readable site name. Absent: the project name."
               ~type_:[ String ] ~min_length:1 () );
           ( "inference",
             Author.schema
               ~description:
                 "Inference provider for the generated local stack documents."
               ~type_:[ String ]
               ~enum:[ String_literal "anthropic"; String_literal "ollama" ]
               () );
           ( "model",
             Author.schema
               ~description:"The primary model bound to roles and jobs."
               ~type_:[ String ] ~min_length:1 () );
           ( "modelLight",
             Author.schema
               ~description:
                 "A light model example emitted in the generated config."
               ~type_:[ String ] ~min_length:1 () );
           ( "embedding",
             Author.schema
               ~description:
                 "Ollama embedding model name, without the ollama: prefix."
               ~type_:[ String ] ~min_length:1 () );
           ( "configName",
             Author.schema
               ~description:
                 "Inference document name. Absent: the provider name."
               ~type_:[ String ] ~min_length:1 () );
           ( "anthropicEndpoint",
             Author.schema ~description:"Anthropic API base URL."
               ~type_:[ String ] ~min_length:1 () );
           ( "ollamaBase",
             Author.schema ~description:"Local Ollama API base URL."
               ~type_:[ String ] ~min_length:1 () );
           ( "ollamaRegistry",
             Author.schema ~description:"Ollama registry base URL."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "apiVersion"; "path"; "domain" ]
       ~additional_properties:(Boolean_schema false) ())
