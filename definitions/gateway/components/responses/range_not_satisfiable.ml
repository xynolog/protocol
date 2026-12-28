open Xynolog_protocol_schema

let v =
  Author.response Gateway "RangeNotSatisfiable"
    {
      description =
        "The representation is not empty, and holds no byte of the range that \
         `Range` asks for: one that begins at `<length>` or later, or the last \
         0 bytes.";
      headers =
        Some
          [
            ( "Content-Range",
              {
                description =
                  "`bytes */<length>`: how many bytes the representation holds.";
                required = true;
                schema =
                  Author.schema ~type_:[ String ] ~pattern:"^bytes \\*/[0-9]+$"
                    ();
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
