open Xynolog_protocol_schema

let kinds = [ "not-yet"; "no-map" ]

let v =
  Author.component "AnchoredTextAbsent"
    (Author.schema
       ~description:
         "There is no coordinate map to serve, and WHY — the distinction a \
          bare null could not carry.\n\n\
          One member covers both absences because neither carries a payload; \
          `kind` alone is the fact. Retryability is legible from the name, \
          deliberately: a caller must not need a lookup table to decide \
          whether to come back."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema
               ~description:
                 "Discriminant, sharing the `kind` field with the \
                  ExtractedText/ExtractionDeclined members so the whole answer \
                  is one flat union.\n\n\
                  `not-yet` — the resource's media type has text that is \
                  derived by reading its content, and nobody has added a text \
                  read from the display's present bytes. RETRY.\n\n\
                  `no-map` — the resource's media type has no derived text, or \
                  the resource has no display, or none with stored bytes. \
                  TERMINAL, until it has another display."
               ~type_:[ String ]
               ~enum:(List.map (fun kind -> Schema.String_literal kind) kinds)
               () );
         ]
       ~required:[ "kind" ] ())
