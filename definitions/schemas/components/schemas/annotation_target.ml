open Xynolog_protocol_schema

let v =
  Author.component "AnnotationTarget"
    (Author.schema
       ~description:
         "W3C Web Annotation target object - source is required, selector is \
          optional"
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema
               ~description:
                 "Stated by the annotation of a span: the target is a part of \
                  its source, which the selector picks out. An annotation of a \
                  resource as a whole states none."
               ~type_:[ String ]
               ~enum:[ String_literal "SpecificResource" ]
               () );
           ( "source",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The id of the resource being annotated" () );
           ( "selector",
             Author.schema
               ~ref_:(Author.ref Annotation_selector.v)
               ~description:
                 "Optional selector to identify a specific segment of the \
                  source resource"
               () );
         ]
       ~required:[ "source" ] ())
