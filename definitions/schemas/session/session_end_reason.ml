open Xynolog_protocol_schema

let v =
  Author.schema_file "session" "SessionEndReason"
    (Author.schema ~title:"SessionEndReason"
       ~description:
         "Why a session ended: `expired`, the issuer refused to renew its \
          token; `refused`, the gateway refused a token its issuer had just \
          issued."
       ~type_:[ String ]
       ~enum:[ String_literal "expired"; String_literal "refused" ]
       ())
