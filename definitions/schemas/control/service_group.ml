open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceGroup"
    (Author.schema ~title:"ServiceGroup"
       ~description:
         "A group of services, as xynolog status reports them and --group \
          names them: a knowledge base's record and its index, the issuer that \
          signs its accounts in, the knowledge workers where people and agents \
          work on it, the providers of its models, and the telemetry that \
          watches them all."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "record";
           String_literal "index";
           String_literal "issuer";
           String_literal "knowledge-workers";
           String_literal "providers";
           String_literal "telemetry";
         ]
       ())
