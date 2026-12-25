open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Media_types_cases

let v =
  Author.table "media-types" "cases" ~stamp
    {
      comment =
        "The rules every SDK reads from \
         definitions/tables/media_types/registry.ml, as cases each SDK runs. \
         `cloneFormat`: the format a clone of a resource takes: its source's \
         base media type when that is one a person can author, and text/plain \
         otherwise, since a clone opens where a person writes. \
         `storageFileName`: a file name made from a resource's title, for \
         whoever proposes where its content goes: the title in lower case, \
         every run of characters that are not a to z or 0 to 9 made one \
         hyphen, none at either end, and then the format's extension. Where \
         the content goes is the caller's to say (contract/flows/YIELD.md), \
         and no SDK sends a name made this way by itself. A title with nothing \
         to keep gives the extension alone, which is no name to propose: it is \
         a hidden file's, and the Archivist refuses it (contract/ARCHIVIST.md, \
         The working tree). `textSource`: where the text of a resource of a \
         format comes from, and the two things that follow from it. A format's \
         parameters and its letter case are not part of its type. A type the \
         registry lists answers as its row says: `decode`, its bytes are its \
         text; `derived`, its text is derived by reading its bytes; `none`, it \
         has no text. A type the registry does not list is `decode` when it is \
         a `text/` type, and `none` otherwise. `yieldsGeometry` is whether \
         that text comes with where each run of it is on a page: a text \
         derived from a PDF does, and a decoded one does not. `derivesText` is \
         whether the text is derived from the bytes, and not decoded from \
         them. Every case states all three: `textSourceOf`, `yieldsGeometryOf` \
         and `derivesTextOf`, each spelled in its SDK's convention \
         (`textSourceOf` is text_source_of).";
      clone_format =
        [
          {
            why = "an authorable source keeps its type";
            source = Some "text/markdown";
            format = "text/markdown";
          };
          {
            why = "parameters are not part of the type";
            source = Some "text/html; charset=iso-8859-1";
            format = "text/html";
          };
          {
            why = "case is not part of the type";
            source = Some "Text/HTML";
            format = "text/html";
          };
          {
            why = "a type nobody authors falls back to plain text";
            source = Some "application/pdf";
            format = "text/plain";
          };
          {
            why = "so does a stored type that is text but not authorable";
            source = Some "text/csv";
            format = "text/plain";
          };
          {
            why = "so does a type the registry does not have";
            source = Some "application/x-unheard-of";
            format = "text/plain";
          };
          {
            why = "and a source that states none";
            source = None;
            format = "text/plain";
          };
        ];
      storage_file_name =
        [
          {
            why = "lower case, spaces to hyphens, the format's extension";
            name = "My Document";
            format = "text/markdown";
            file_name = "my-document.md";
          };
          {
            why =
              "a run of anything else is one hyphen, and none is left at \
               either end";
            name = "  Hello, World!  ";
            format = "text/plain";
            file_name = "hello-world.txt";
          };
          {
            why = "letters outside a to z are not kept";
            name = "Café Über 2";
            format = "text/html";
            file_name = "caf-ber-2.html";
          };
          {
            why = "digits are";
            name = "2026 Q3";
            format = "application/pdf";
            file_name = "2026-q3.pdf";
          };
          {
            why = "MP4 audio is .m4a, since .mp4 is video's";
            name = "Voice Memo 12";
            format = "audio/mp4";
            file_name = "voice-memo-12.m4a";
          };
          {
            why = "a name with nothing to keep is the extension alone";
            name = "***";
            format = "text/markdown";
            file_name = ".md";
          };
          {
            why =
              "a hyphen in the name is a character like any other that is not \
               kept";
            name = "-a--b-";
            format = "text/plain";
            file_name = "a-b.txt";
          };
          {
            why = "lower case is Unicode's: the Kelvin sign is a k";
            name = "K2";
            format = "text/plain";
            file_name = "k2.txt";
          };
        ];
      text_source =
        [
          {
            why = "a text type the registry lists: its bytes are its text";
            format = "text/markdown";
            text_source = "decode";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why =
              "a type the registry lists as decoded need not be a text/ type";
            format = "application/json";
            text_source = "decode";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why =
              "a PDF's text is derived by reading its bytes, and comes with \
               where each run of it is on a page";
            format = "application/pdf";
            text_source = "derived";
            yields_geometry = true;
            derives_text = true;
          };
          {
            why = "an image has no text";
            format = "image/png";
            text_source = "none";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why = "nor has an archive, which the registry lists too";
            format = "application/zip";
            text_source = "none";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why =
              "nor has an anchored text, which is another's text and has none \
               of its own";
            format = "application/vnd.xynolog.anchored-text+json";
            text_source = "none";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why = "parameters are not part of the type";
            format = "application/pdf; version=1.7";
            text_source = "derived";
            yields_geometry = true;
            derives_text = true;
          };
          {
            why = "case is not part of the type";
            format = "APPLICATION/PDF";
            text_source = "derived";
            yields_geometry = true;
            derives_text = true;
          };
          {
            why =
              "a text/ type the registry does not list is decoded: the type \
               says of itself that it is text";
            format = "text/x-unheard-of";
            text_source = "decode";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why =
              "and so is one written in capitals and with parameters, which \
               are not part of that type either";
            format = "TEXT/X-Unheard-Of; charset=iso-8859-1";
            text_source = "decode";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why = "any other type the registry does not list has no text";
            format = "application/x-unheard-of";
            text_source = "none";
            yields_geometry = false;
            derives_text = false;
          };
          {
            why = "an empty format is no type, and has no text";
            format = "";
            text_source = "none";
            yields_geometry = false;
            derives_text = false;
          };
        ];
    }
