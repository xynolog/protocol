open Xynolog_protocol_schema

let v =
  Author.component "GivenTextUpload"
    (Author.schema
       ~description:
         "The multipart upload of a text a model is given beside a \
          conversation: its instructions, or the definitions of its tools. A \
          client sends it to the gateway's `POST /conversations/given`, which \
          forwards it untouched to the Archivist's route of the same path. The \
          same text is one resource, whoever sends it and for whichever \
          conversation, so an upload says nothing else of it."
       ~type_:[ Object ]
       ~properties:
         [
           ("madeAs", Author.schema ~ref_:(Author.ref Given_text_kind.v) ());
           ( "file",
             Author.schema ~ref_:(Author.ref Binary.v)
               ~description:
                 "The text, in UTF-8. Tool definitions are JSON, spelled in \
                  any way: the knowledge base keeps them as canonical JSON, so \
                  that the same tools are the same text."
               () );
         ]
       ~required:[ "madeAs"; "file" ] ())
