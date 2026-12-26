open Xynolog_protocol_schema

let v =
  Author.component "AnchoredTextJobDone"
    (Author.schema
       ~description:
         "What a `yield` job that yields an anchored text reports, where it \
          read a text or added nothing. Where the resource has no text to \
          read, that is added as a decline, and the job reports JobDeclined."
       ~type_:[ Object ]
       ~properties:
         [
           ( "anchoredText",
             Author.schema
               ~description:
                 "What became of the text. `added`: the resource has it. The \
                  rest say why nothing was added. `already-there`: the \
                  resource has an anchored text of its display's bytes, and \
                  the job does not name it as the one to replace. \
                  `content-changed`: the display has other bytes than the text \
                  was read from. `other-media-type`: the display is not of the \
                  job's `mediaType`."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "added";
                   String_literal "already-there";
                   String_literal "content-changed";
                   String_literal "other-media-type";
                 ]
               () );
         ]
       ~required:[ "anchoredText" ]
       ~additional_properties:(Boolean_schema false) ())
