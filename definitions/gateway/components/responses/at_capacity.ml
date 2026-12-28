open Xynolog_protocol_schema

let v =
  Author.response Gateway "AtCapacity"
    {
      description =
        "The gateway holds as much as it can: the bytes queued for its streams \
         have reached its capacity (GatewayConfig `capacity`). The body's \
         `code` is `capacity`. Nothing about the caller is at fault; \
         `Retry-After` is the number of seconds to wait before trying again.";
      headers =
        Some
          [
            ( "Retry-After",
              {
                description = "Seconds to wait before trying again.";
                required = true;
                schema = Author.schema ~type_:[ String ] ~pattern:"^[0-9]+$" ();
              } );
          ];
      content =
        Some
          [
            ( "application/json",
              {
                schema =
                  Author.schema
                    ~ref_:(Author.ref Definitions_schemas.Limit_refusal.v)
                    ();
              } );
          ];
    }
