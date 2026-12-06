open Xynolog_protocol_schema

let v =
  Author.response Gateway "PayloadTooLarge"
    {
      description =
        "The body is larger than the operation's \
         `x-xynolog-limits.maxBodyBytes`. A body whose Content-Length says so \
         is refused before any of it is read; one sent without a length is \
         refused once more than that has arrived.";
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
