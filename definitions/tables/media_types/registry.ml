open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Media_types_registry

let v =
  Author.table "media-types" "registry" ~stamp
    {
      comment =
        "The media types a knowledge base admits, and what the system can do \
         with each. A row's `mediaType` is a member of the \
         `SupportedMediaType` schema, and every member has exactly one row: \
         the generators refuse a registry and an enum that disagree. Admission \
         is membership: every row is storable, nameable and uploadable. The \
         capabilities say what more there is. `render` is the viewer a reader \
         mounts (`none`: metadata and a download). `anchoring` is the \
         annotation model: character-offset text selectors, spatial geometry, \
         or a media fragment, which is a span of a recording's time. \
         `textSource` is where a type's text comes from: decoded from its own \
         bytes, derived by reading them (`derived`), or nowhere. A resource \
         has an anchored text only where its display's text is derived. \
         `authorable` types are offered where a person writes a resource, and \
         a clone keeps its source's type only when it is one. `generatable` \
         types are ones the generation worker can produce. `application/pdf` \
         is one because the worker compiles Typst the model writes. Every row \
         whose `render` and `anchoring` are `none` is stored, named and \
         downloadable and nothing more: a deliberate admission, promoted by \
         editing its row. `extension` is the one a stored name takes, with its \
         dot. ROW ORDER MATTERS: two types that share an extension (.xml, \
         .yaml, .js, .ts, .webm, .json) resolve, from the extension, to the \
         first row that states it. The video rows are before the audio rows so \
         that .webm is video. `extensionAliases` are other spellings of an \
         extension a file may carry, each with the extension a row states that \
         it is read as. The rules read from this table (which format a clone \
         takes, the file name a title makes) are held in every SDK by \
         definitions/tables/media_types/cases.ml. No row is named \
         `audio/x-m4a`, which is what Chrome, Safari and macOS call a .m4a \
         file: IANA registers `audio/mp4`, and a client goes by the extension \
         of a file whose type has no row. `application/vnd.apple.drawing` is \
         Xynolog's own name for what Apple calls `com.apple.drawing`, a \
         drawing's Apple Pencil strokes: neither Apple nor IANA names a media \
         type for it. If one does, the row takes that name. \
         `application/vnd.xynolog.anchored-text+json` is the anchored text of \
         a resource. No upload gives it to any other file.";
      render = [ "text"; "image"; "pdf"; "audio"; "video"; "none" ];
      anchoring = [ "text-selector"; "spatial"; "media-fragment"; "none" ];
      text_source = [ "decode"; "derived"; "none" ];
      extension_aliases =
        [
          (".markdown", ".md");
          (".htm", ".html");
          (".jpeg", ".jpg");
          (".yml", ".yaml");
        ];
      media_types =
        [
          {
            media_type = "text/markdown";
            extension = ".md";
            label = "Markdown";
            render = "text";
            anchoring = "text-selector";
            text_source = "decode";
            authorable = true;
            uploadable = true;
            generatable = true;
          };
          {
            media_type = "text/plain";
            extension = ".txt";
            label = "Plain Text";
            render = "text";
            anchoring = "text-selector";
            text_source = "decode";
            authorable = true;
            uploadable = true;
            generatable = true;
          };
          {
            media_type = "text/html";
            extension = ".html";
            label = "HTML";
            render = "text";
            anchoring = "text-selector";
            text_source = "decode";
            authorable = true;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/json";
            extension = ".json";
            label = "JSON";
            render = "text";
            anchoring = "text-selector";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/png";
            extension = ".png";
            label = "PNG image";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/jpeg";
            extension = ".jpg";
            label = "JPEG image";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/pdf";
            extension = ".pdf";
            label = "PDF";
            render = "pdf";
            anchoring = "spatial";
            text_source = "derived";
            authorable = false;
            uploadable = true;
            generatable = true;
          };
          {
            media_type = "text/css";
            extension = ".css";
            label = "CSS";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/csv";
            extension = ".csv";
            label = "CSV";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/xml";
            extension = ".xml";
            label = "XML";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/xml";
            extension = ".xml";
            label = "XML";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/yaml";
            extension = ".yaml";
            label = "YAML";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/x-yaml";
            extension = ".yaml";
            label = "YAML";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/javascript";
            extension = ".js";
            label = "JavaScript";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/javascript";
            extension = ".js";
            label = "JavaScript";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-typescript";
            extension = ".ts";
            label = "TypeScript";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/typescript";
            extension = ".ts";
            label = "TypeScript";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-python";
            extension = ".py";
            label = "Python source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-java";
            extension = ".java";
            label = "Java source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-c";
            extension = ".c";
            label = "C source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-c++";
            extension = ".cpp";
            label = "C++ source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-csharp";
            extension = ".cs";
            label = "C# source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-go";
            extension = ".go";
            label = "Go source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-rust";
            extension = ".rs";
            label = "Rust source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-ruby";
            extension = ".rb";
            label = "Ruby source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-php";
            extension = ".php";
            label = "PHP source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-swift";
            extension = ".swift";
            label = "Swift source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-kotlin";
            extension = ".kt";
            label = "Kotlin source";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "text/x-shell";
            extension = ".sh";
            label = "Shell script";
            render = "none";
            anchoring = "none";
            text_source = "decode";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/msword";
            extension = ".doc";
            label = "Word document (legacy)";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type =
              "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
            extension = ".docx";
            label = "Word document";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/vnd.ms-excel";
            extension = ".xls";
            label = "Excel spreadsheet (legacy)";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type =
              "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
            extension = ".xlsx";
            label = "Excel spreadsheet";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/vnd.ms-powerpoint";
            extension = ".ppt";
            label = "PowerPoint presentation (legacy)";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type =
              "application/vnd.openxmlformats-officedocument.presentationml.presentation";
            extension = ".pptx";
            label = "PowerPoint presentation";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/zip";
            extension = ".zip";
            label = "ZIP archive";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/gzip";
            extension = ".gz";
            label = "Gzip archive";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/x-tar";
            extension = ".tar";
            label = "TAR archive";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/x-7z-compressed";
            extension = ".7z";
            label = "7z archive";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/octet-stream";
            extension = ".bin";
            label = "Binary";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/wasm";
            extension = ".wasm";
            label = "WebAssembly module";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/gif";
            extension = ".gif";
            label = "GIF image";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/webp";
            extension = ".webp";
            label = "WebP image";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/svg+xml";
            extension = ".svg";
            label = "SVG image";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/bmp";
            extension = ".bmp";
            label = "BMP image";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/tiff";
            extension = ".tiff";
            label = "TIFF image";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "image/x-icon";
            extension = ".ico";
            label = "Icon";
            render = "image";
            anchoring = "spatial";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/vnd.apple.drawing";
            extension = ".drawing";
            label = "Apple Pencil drawing";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "application/vnd.xynolog.anchored-text+json";
            extension = ".json";
            label = "Anchored text";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "video/mp4";
            extension = ".mp4";
            label = "MP4 video";
            render = "video";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "video/mpeg";
            extension = ".mpeg";
            label = "MPEG video";
            render = "video";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "video/webm";
            extension = ".webm";
            label = "WebM video";
            render = "video";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "video/ogg";
            extension = ".ogv";
            label = "Ogg video";
            render = "video";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "video/quicktime";
            extension = ".mov";
            label = "QuickTime video";
            render = "video";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "video/x-msvideo";
            extension = ".avi";
            label = "AVI video";
            render = "video";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "audio/mpeg";
            extension = ".mp3";
            label = "MP3 audio";
            render = "audio";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "audio/wav";
            extension = ".wav";
            label = "WAV audio";
            render = "audio";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "audio/ogg";
            extension = ".ogg";
            label = "Ogg audio";
            render = "audio";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "audio/webm";
            extension = ".webm";
            label = "WebM audio";
            render = "audio";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "audio/aac";
            extension = ".aac";
            label = "AAC audio";
            render = "audio";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "audio/flac";
            extension = ".flac";
            label = "FLAC audio";
            render = "audio";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "audio/mp4";
            extension = ".m4a";
            label = "M4A audio";
            render = "audio";
            anchoring = "media-fragment";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "font/woff";
            extension = ".woff";
            label = "WOFF font";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "font/woff2";
            extension = ".woff2";
            label = "WOFF2 font";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "font/ttf";
            extension = ".ttf";
            label = "TrueType font";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
          {
            media_type = "font/otf";
            extension = ".otf";
            label = "OpenType font";
            render = "none";
            anchoring = "none";
            text_source = "none";
            authorable = false;
            uploadable = true;
            generatable = false;
          };
        ];
    }
