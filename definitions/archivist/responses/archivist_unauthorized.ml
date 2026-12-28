open Xynolog_protocol_schema

let v =
  Author.response Archivist "ArchivistUnauthorized"
    {
      description =
        "No bearer token, or one that does not verify against the knowledge \
         base's trusted issuer or carries no `xynolog-service` role (see the \
         `serviceAccount` scheme). The body never says which.";
      headers =
        Some
          [
            ( "WWW-Authenticate",
              {
                description =
                  "`Bearer` when no token was presented; `Bearer \
                   error=\"invalid_token\"` when one was presented and refused \
                   (RFC 6750 §3).";
                required = true;
                schema =
                  Author.schema ~type_:[ String ]
                    ~pattern:"^Bearer( error=\"invalid_token\")?$" ();
              } );
          ];
      content =
        Some
          [
            ( "application/json",
              {
                schema =
                  Author.schema
                    ~ref_:(Author.ref Definitions_schemas.Error_response.v)
                    ();
              } );
          ];
    }
