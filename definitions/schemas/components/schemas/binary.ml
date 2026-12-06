open Xynolog_protocol_schema

let v =
  Author.component "Binary"
    (Author.schema
       ~description:
         "Bytes held whole: all of them at once, read as often as wanted. In \
          JSON, the standard base64 of the bytes, padded (RFC 4648 section 4), \
          as json/binary-cases.json states it."
       ~type_:[ String ] ~format:Binary ())
