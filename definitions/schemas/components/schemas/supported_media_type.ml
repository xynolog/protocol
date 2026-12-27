open Xynolog_protocol_schema

let v =
  Author.component "SupportedMediaType"
    (Author.schema
       ~description:
         "Base MIME types (no parameters) admitted by Xynolog. Membership is \
          the create/yield gate — every member is storable, nameable, and \
          uploadable. What more the system can do with a type (render, \
          annotate, extract text, author) is curated per type in \
          @xynolog/core's media-type registry, which is keyed by this enum."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "text/plain";
           String_literal "text/markdown";
           String_literal "text/html";
           String_literal "text/css";
           String_literal "text/csv";
           String_literal "text/xml";
           String_literal "application/json";
           String_literal "application/xml";
           String_literal "application/yaml";
           String_literal "application/x-yaml";
           String_literal "application/pdf";
           String_literal "application/msword";
           String_literal
             "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
           String_literal "application/vnd.ms-excel";
           String_literal
             "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
           String_literal "application/vnd.ms-powerpoint";
           String_literal
             "application/vnd.openxmlformats-officedocument.presentationml.presentation";
           String_literal "application/zip";
           String_literal "application/gzip";
           String_literal "application/x-tar";
           String_literal "application/x-7z-compressed";
           String_literal "application/octet-stream";
           String_literal "application/wasm";
           String_literal "image/png";
           String_literal "image/jpeg";
           String_literal "image/gif";
           String_literal "image/webp";
           String_literal "image/svg+xml";
           String_literal "image/bmp";
           String_literal "image/tiff";
           String_literal "image/x-icon";
           String_literal "application/vnd.apple.drawing";
           String_literal Page_anchored_text.media_type;
           String_literal "video/mp4";
           String_literal "video/mpeg";
           String_literal "video/webm";
           String_literal "video/ogg";
           String_literal "video/quicktime";
           String_literal "video/x-msvideo";
           String_literal "audio/mpeg";
           String_literal "audio/wav";
           String_literal "audio/ogg";
           String_literal "audio/webm";
           String_literal "audio/aac";
           String_literal "audio/flac";
           String_literal "audio/mp4";
           String_literal "text/javascript";
           String_literal "application/javascript";
           String_literal "text/x-typescript";
           String_literal "application/typescript";
           String_literal "text/x-python";
           String_literal "text/x-java";
           String_literal "text/x-c";
           String_literal "text/x-c++";
           String_literal "text/x-csharp";
           String_literal "text/x-go";
           String_literal "text/x-rust";
           String_literal "text/x-ruby";
           String_literal "text/x-php";
           String_literal "text/x-swift";
           String_literal "text/x-kotlin";
           String_literal "text/x-shell";
           String_literal "font/woff";
           String_literal "font/woff2";
           String_literal "font/ttf";
           String_literal "font/otf";
         ]
       ())
