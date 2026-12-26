open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "MediaUrl"
    (Author.schema ~title:"MediaUrl"
       ~description:
         "An address that opens one file of a resource by itself, for what is \
          given an address and nothing else: an image, a media player, a \
          download link (contract/TRANSPORT-HTTP.md, An address that opens one \
          file)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "url",
             Author.schema
               ~description:
                 "The address, under the client's own base URL. Whoever holds \
                  it can read the file until it ends."
               ~type_:[ String ] () );
           ( "expiresInSeconds",
             Author.schema
               ~ref_:
                 (Author.ref_at Media_token_response.v
                    "/properties/expiresInSeconds")
               ~description:
                 "How long the address is good for, from when the gateway \
                  minted the token in it. A read begun by then is answered \
                  whole."
               () );
         ]
       ~required:[ "url"; "expiresInSeconds" ]
       ~additional_properties:(Boolean_schema false) ())
