open Xynolog_protocol_schema

let v =
  Author.parameter Gateway "Tracestate"
    {
      name = "tracestate";
      in_ = Header;
      required = false;
      description =
        Some
          "The W3C trace context's `tracestate`, when the request's trace has \
           one: carried on with its `traceparent`, and read only with one.";
      schema = Author.schema ~type_:[ String ] ~min_length:1 ();
    }
