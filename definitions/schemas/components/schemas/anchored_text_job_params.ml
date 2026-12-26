open Xynolog_protocol_schema

let v =
  Author.component "AnchoredTextJobParams"
    (Author.schema
       ~description:
         "The parameters of a `yield` job that yields a resource's anchored \
          text. The resource is the `job:create`'s own `resourceId`. Whoever \
          holds the job reads the resource's display and adds the text to the \
          resource, or a decline that says why it has none."
       ~type_:[ Object ]
       ~properties:
         [
           ( "yields",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal Yielded.anchored_text ]
               () );
           ( "mediaType",
             Author.schema
               ~ref_:(Author.ref Derived_text_media_type.v)
               ~description:
                 "The media type of the resource's display, without its \
                  parameters and in lower case: of the file the text is read \
                  from, which a worker says it reads. Where the display is of \
                  another type, nothing is added."
               () );
           ( "contentChecksum",
             Author.schema
               ~description:
                 "The checksum of the bytes whose text is wanted: the \
                  display's, when the job is asked for. Where the display has \
                  other bytes once a worker begins, nothing is added: their \
                  text is another job's."
               ~type_:[ String ]
               ~pattern:("^" ^ Representation.checksum ^ "$")
               () );
           ( "replaces",
             Author.schema
               ~description:
                 "The checksum of the anchored text this one is to take the \
                  place of, which was read from the same bytes. Where those \
                  have a text that is not named here, nothing is added."
               ~type_:[ String ]
               ~pattern:("^" ^ Representation.checksum ^ "$")
               () );
         ]
       ~required:[ "yields"; "mediaType"; "contentChecksum" ]
       ~additional_properties:(Boolean_schema false) ())
