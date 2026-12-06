open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "PendingAnnotation"
    (Author.schema ~title:"PendingAnnotation"
       ~description:
         "The annotation a mark state unit is composing, from the selection a \
          request asked for, until it is submitted or cancelled."
       ~type_:[ Object ]
       ~properties:
         [
           ( "selector",
             Author.schema ~ref_:(Author.ref Annotation_selector.v) () );
           ("motivation", Author.schema ~ref_:(Author.ref Motivation.v) ());
         ]
       ~required:[ "selector"; "motivation" ]
       ~additional_properties:(Boolean_schema false) ())
