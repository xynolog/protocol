open Xynolog_protocol_schema

let v =
  Author.component "YieldJobFilter"
    (Author.schema
       ~description:
         "`yield` jobs that yield one thing: a resource, or the anchored text \
          of a file of one media type."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "yield" ] ()
           );
           ( "params",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ("yields", Author.schema ~ref_:(Author.ref Yielded.v) ());
                   ( "mediaType",
                     Author.schema
                       ~ref_:(Author.ref Derived_text_media_type.v)
                       ~description:
                         "The type of file whose text is yielded. Stated where \
                          that is what is yielded, and nowhere else."
                       () );
                 ]
               ~required:[ "yields" ]
               ~one_of:
                 [
                   Author.schema
                     ~properties:
                       [
                         ( "yields",
                           Author.schema
                             ~enum:[ String_literal Yielded.resource ]
                             () );
                       ]
                     ~not_:(Author.schema ~required:[ "mediaType" ] ())
                     ();
                   Author.schema
                     ~properties:
                       [
                         ( "yields",
                           Author.schema
                             ~enum:[ String_literal Yielded.anchored_text ]
                             () );
                       ]
                     ~required:[ "mediaType" ] ();
                 ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "jobType"; "params" ]
       ~additional_properties:(Boolean_schema false) ())
