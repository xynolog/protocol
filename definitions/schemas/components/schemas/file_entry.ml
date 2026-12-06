open Xynolog_protocol_schema

let v =
  Author.component "FileEntry"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "file" ] ()
           );
           ( "name",
             Author.schema ~description:"Entry name (basename)"
               ~type_:[ String ] () );
           ( "path",
             Author.schema ~description:"Path relative to project root"
               ~type_:[ String ] () );
           ( "size",
             Author.schema ~description:"File size in bytes" ~type_:[ Integer ]
               ~minimum:0. ~maximum:9007199254740991. () );
           ( "mtime",
             Author.schema ~description:"Last modified time (ISO 8601)"
               ~type_:[ String ] ~format:Date_time () );
           ( "tracked",
             Author.schema
               ~description:
                 "True if this file is a tracked resource in the Knowledge Base"
               ~type_:[ Boolean ] () );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"Resource ID (only when tracked is true)" () );
           ( "entityTypes",
             Author.schema
               ~description:
                 "Entity types assigned to this resource (only when tracked is \
                  true)"
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "annotationCount",
             Author.schema
               ~description:
                 "Number of annotations on this resource (only when tracked is \
                  true)"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "creator",
             Author.schema
               ~description:
                 "DID of the resource's creator — the first of its derived \
                  `wasAttributedTo`, the requester as the knowledge base \
                  recorded it (only when tracked is true)"
               ~type_:[ String ] () );
         ]
       ~required:[ "type"; "name"; "path"; "size"; "mtime"; "tracked" ]
       ~additional_properties:(Boolean_schema false) ())
