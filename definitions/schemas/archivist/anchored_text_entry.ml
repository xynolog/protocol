open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "AnchoredTextEntry"
    (Author.schema
       ~description:
         "One entry of the anchored-text store: the file \
          `<ab>/<cd>/<key>.json` under the store's directory, where the key is \
          the SHA-256 of the bytes the text was extracted from, in hex. The \
          Smelter derives it and stores it over the Archivist's HTTP surface \
          (`AnchoredTextWrite`); the Archivist writes it, as compact JSON with \
          `v` and `stamp` first, to a sibling temporary file renamed onto the \
          path. The stamp the Smelter states (`AnchoredTextStamp`) is kept, \
          followed by a newline, in the file `STAMP` at the store's root."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Anchored_text_extracted_entry.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_declined_entry.v) ();
         ]
       ())
