open Xynolog_protocol_schema

let v =
  Author.parameter Gateway "Traceparent"
    {
      name = "traceparent";
      in_ = Header;
      required = false;
      description =
        Some
          "The W3C trace context's `traceparent`: the trace and span the \
           request is made in. The gateway's span of the request is that \
           span's child, and every frame it publishes for the request travels \
           in the same trace (contract/EVENT-BUS.md § Trace context on a \
           relayed frame). Without one, or with one it cannot read, which it \
           reads as none (W3C Trace Context § 3.2), the gateway roots a trace \
           of its own.";
      schema = Author.schema ~type_:[ String ] ~min_length:1 ();
    }
