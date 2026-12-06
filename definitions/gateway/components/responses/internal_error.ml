open Xynolog_protocol_schema

let v =
  Author.response Gateway "InternalError"
    {
      description =
        "The service failed in a way no other status describes. The body is an \
         ErrorResponse like every other error.";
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
