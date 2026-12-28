open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityWorkersGrantParams"
    (Author.schema ~title:"IdentityWorkersGrantParams"
       ~description:
         "Let a worker somebody else runs in to one local knowledge base's \
          launcher-managed Keycloak realm, by the public half of its key."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ("target", Author.schema ~ref_:(Author.ref Local_target.v) ());
           ( "name",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:
                 "What the worker is called at this knowledge base. A name \
                  this machine's own worker has there is refused."
               () );
           ( "key",
             Author.schema
               ~description:
                 "The public half of the worker's key, as xynolog worker key \
                  prints it on the machine that runs the worker: a JWK Set of \
                  one RSA key, or its PEM. A private key is refused, and \
                  nothing is registered."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "apiVersion"; "target"; "name"; "key" ]
       ~additional_properties:(Boolean_schema false) ())
