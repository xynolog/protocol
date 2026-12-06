open Xynolog_protocol_schema

let v =
  Author.response Gateway "ServiceUnavailable"
    {
      description =
        "The Archivist, which holds the knowledge base's record and bytes, \
         could not be reached or refused the gateway.";
      headers = None;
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
