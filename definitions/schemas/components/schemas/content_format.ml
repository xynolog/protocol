open Xynolog_protocol_schema

let v =
  Author.component "ContentFormat"
    (Author.schema
       ~description:
         "Content format as a MIME type, optionally with parameters. The base \
          type (everything before the first ';') MUST be a SupportedMediaType; \
          parameters such as charset are preserved as metadata. It holds no \
          ASCII control code but a tab: a file is answered with it as its \
          Content-Type, which carries none. Semantic validation happens in \
          code at the create/yield boundary — there is deliberately no pattern \
          here, the vocabulary lives in SupportedMediaType. Examples: \
          text/plain, text/plain; charset=iso-8859-1, text/markdown; \
          charset=windows-1252, image/png, application/pdf"
       ~type_:[ String ]
       ~examples:[ `String "text/plain; charset=utf-8" ]
       ())
