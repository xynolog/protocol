open Xynolog_protocol_schema

let v =
  Author.component "AnnotationReference"
    (Author.schema
       ~description:"An annotation elsewhere that refers to a resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "annotation" ]
               () );
           ( "id",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:"Reference annotation ID" () );
           ( "resourceName",
             Author.schema
               ~description:
                 "Name of the resource containing the reference. Absent where \
                  no description of that resource is held, and where its name \
                  is empty."
               ~type_:[ String ] ~min_length:1 () );
           ( "target",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "source",
                     Author.schema ~ref_:(Author.ref Resource_id.v)
                       ~description:"ID of resource containing the reference" ()
                   );
                   ( "selector",
                     Author.schema ~type_:[ Object ]
                       ~properties:
                         [
                           ( "exact",
                             Author.schema
                               ~description:
                                 "The selected text that references this \
                                  resource"
                               ~type_:[ String ] () );
                         ]
                       ~required:[ "exact" ] () );
                 ]
               ~required:[ "source"; "selector" ] () );
         ]
       ~required:[ "kind"; "id"; "target" ] ())
