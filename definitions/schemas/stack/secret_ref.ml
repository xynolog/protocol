open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "SecretRef"
    (Author.schema ~title:"SecretRef"
       ~description:
         "A secret the document names and does not hold. The launcher hands it \
          to the service that needs it, from where the reference says it is."
       ~type_:[ Object ]
       ~properties:
         [
           ( "fromEnv",
             Author.schema
               ~description:
                 "The environment variable that holds the secret where the \
                  launcher runs. Unset, the start that needs it is refused."
               ~type_:[ String ] ~pattern:"^[A-Za-z_][A-Za-z0-9_]*$" () );
         ]
       ~required:[ "fromEnv" ] ~additional_properties:(Boolean_schema false) ())
