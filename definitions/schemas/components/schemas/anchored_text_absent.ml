open Xynolog_protocol_schema

(* What a resource's descriptor alone can say of its anchored text. *)
let of_a_descriptor = [ "not-yet"; "no-map" ]

let v =
  Author.component "AnchoredTextAbsent"
    (Author.schema
       ~description:
         "There is no coordinate map to serve, and WHY — the distinction a \
          bare null could not carry.\n\n\
          One member covers all three absences because none carries a payload; \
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
                  derived by reading its content, and the store holds no entry \
                  for this content: the Smelter has not read it yet, or the \
                  entry was lost (a loss the Smelter's reconcile pass \
                  re-derives). RETRY.\n\n\
                  `no-map` — the resource's media type has no derived text, so \
                  no entry exists and none will until the type is given a \
                  reader. Decided by the media type alone, and answered at \
                  once. TERMINAL.\n\n\
                  `unknown` — no content identity to look up: the resource is \
                  not in the view store, or its display carries no checksum. \
                  TERMINAL."
               ~type_:[ String ]
               ~enum:
                 (List.map
                    (fun kind -> Schema.String_literal kind)
                    (of_a_descriptor @ [ "unknown" ]))
               () );
         ]
       ~required:[ "kind" ] ())
