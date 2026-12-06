open Xynolog_protocol_schema

let v =
  Author.component "KbEndpoint"
    (Author.schema
       ~description:
         "How a knowledge base is reached: a gateway over HTTP, or a knowledge \
          base the host process has loaded. Told apart by `kind`. Only what \
          builds a transport, or signs in at an issuer, reads it."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Http_endpoint.v) ();
           Author.schema ~ref_:(Author.ref Local_endpoint.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:[ ("http", Http_endpoint.v); ("local", Local_endpoint.v) ]
            "kind")
       ())
