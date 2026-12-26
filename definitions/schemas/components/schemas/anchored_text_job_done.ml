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
                 "What became of the text. `added`: the bytes the job is for \
                  have it. The rest say why nothing was added. \
                  `other-media-type`: the resource has no display, or one that \
                  is not of the job's `mediaType`. `other-content`: the \
                  display had other bytes than the job's when a worker began, \
                  as when the resource was given new content before that. \
                  `already-there`: the bytes have an anchored text, and the \
                  job does not name it as the one to replace. \
                  `content-unrecorded`: the display's file holds bytes the \
                  record does not say it has, as when new content was saved \
                  there and is not recorded yet."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "added";
                   String_literal "other-media-type";
                   String_literal "other-content";
                   String_literal "already-there";
                   String_literal "content-unrecorded";
                 ]
               () );
         ]
       ~required:[ "anchoredText" ]
       ~additional_properties:(Boolean_schema false) ())
