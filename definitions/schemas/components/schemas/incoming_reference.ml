open Xynolog_protocol_schema

let v =
  Author.component "IncomingReference"
    (Author.schema
       ~description:
         "What refers to a resource from elsewhere: an annotation, or a \
          conversation. Tell them apart by `kind`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Annotation_reference.v) ();
           Author.schema ~ref_:(Author.ref Conversation_reference.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("annotation", Annotation_reference.v);
                ("conversation", Conversation_reference.v);
              ]
            "kind")
       ())
