open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DiscoveryAbsentReason"
    (Author.schema ~title:"DiscoveryAbsentReason"
       ~description:
         "Why a client that read a launcher's discovery document found no \
          launcher: one of the reasons of \
          definitions/tables/client/discovery_absent.ml, which says what each \
          means."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "not-found";
           String_literal "not-json";
           String_literal "invalid";
           String_literal "unsupported-version";
           String_literal "unreadable";
         ]
       ())
