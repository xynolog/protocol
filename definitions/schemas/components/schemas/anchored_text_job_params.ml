open Xynolog_protocol_schema

let v =
  Author.component "AnchoredTextJobParams"
    (Author.schema
       ~description:
         "The parameters of a `yield` job that yields a resource's anchored \
          text. The resource is the `job:create`'s own `resourceId`. Whoever \
          holds the job reads the bytes the resource's display has when it \
          begins, and adds the text to the resource as theirs, or a decline \
          that says why they have none."
       ~type_:[ Object ]
       ~properties:
         [
           ( "yields",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal Job_yield.anchored_text ]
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
           ( "replaces",
             Author.schema
               ~description:
                 "The checksum of the anchored text this one is to take the \
                  place of. Where the bytes the display has by then have a \
                  text that is not named here, nothing is added. Where they \
                  have none, this says nothing."
               ~type_:[ String ]
               ~pattern:("^" ^ Representation.checksum ^ "$")
               () );
         ]
       ~required:[ "yields"; "mediaType" ]
       ~additional_properties:(Boolean_schema false) ())
