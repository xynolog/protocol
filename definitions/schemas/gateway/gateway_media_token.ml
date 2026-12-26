open Xynolog_protocol_schema

let v =
  Author.table_schema "gateway" "media-token"
    (Author.schema
       ~description:
         "definitions/tables/gateway/media_token.ml: what a media token is."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "header",
             Author.schema ~description:"Its JOSE header, exactly."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "alg",
                     Author.schema ~type_:[ String ]
                       ~enum:[ String_literal "HS256" ] () );
                   ( "typ",
                     Author.schema ~type_:[ String ]
                       ~enum:[ String_literal "JWT" ] () );
                 ]
               ~required:[ "alg"; "typ" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "claims",
             Author.schema
               ~description:
                 "Its claims beside `iat` and `exp`, each filled as the table \
                  says."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "purpose",
                     Author.schema ~type_:[ String ]
                       ~enum:[ String_literal "media" ] () );
                   ( "iss",
                     Author.schema ~type_:[ String ]
                       ~enum:[ String_literal "{domain}" ]
                       () );
                   ( "sub",
                     Author.schema ~type_:[ String ]
                       ~enum:[ String_literal "{resourceId}" ]
                       () );
                   ( "checksum",
                     Author.schema ~type_:[ String ]
                       ~enum:[ String_literal "{checksum}" ]
                       () );
                 ]
               ~required:[ "purpose"; "iss"; "sub"; "checksum" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "lifetimeSeconds",
             Author.schema ~description:"`exp` less `iat`." ~type_:[ Integer ]
               ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "$comment"; "header"; "claims"; "lifetimeSeconds" ]
       ~additional_properties:(Boolean_schema false) ())
