open Xynolog_protocol_schema

let v =
  Author.response Gateway "TooManyRequests"
    {
      description =
        "A limit on the caller was met; the body's `code` names which. \
         `Retry-After` is the number of seconds after which the refusal will \
         have lifted. For `unanswered-requests` that is when the client's \
         oldest unanswered request expires; a reply to any of them frees a \
         slot sooner. A `refusal-rate` refusal answers a refused credential: a \
         client that can renew its token does not wait, it renews and sends \
         again.";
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
