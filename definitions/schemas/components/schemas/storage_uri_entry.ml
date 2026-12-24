open Xynolog_protocol_schema

let v =
  Author.component "StorageUriEntry"
    (Author.schema
       ~description:
         "One entry of the storage-uri index: the file \
          `projections/storage-uri/<ab>/<cd>/<sha256 of the URI, hex>.json` \
          under the state directory. It answers which resource holds the file \
          at a place in the working tree, as its display or as another of its \
          representations. Written as JSON indented by two spaces, `uri` \
          first."
       ~type_:[ Object ]
       ~properties:
         [
           ( "uri",
             Author.schema
               ~description:
                 "The one URI of a place in the working tree: `file://` and \
                  its path from the knowledge base's root, with no `/` before \
                  it and no empty or `.` part, however the record spells it."
               ~type_:[ String ] () );
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
         ]
       ~required:[ "uri"; "resourceId" ]
       ~additional_properties:(Boolean_schema false) ())
