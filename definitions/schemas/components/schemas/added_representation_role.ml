open Xynolog_protocol_schema

(* A resource has its display already, and no upload adds an anchored text. *)
let never_added = [ "display"; "anchored-text" ]

let v =
  Author.component "AddedRepresentationRole"
    (Author.schema
       ~description:
         "What a file added to a resource is for, as Representation's `rel` \
          says it. Never `display`: a resource has one, the file it was \
          created with. Never `anchored-text`: no upload adds one."
       ~type_:[ String ]
       ~enum:
         (Representation.roles_enum
            (List.filter
               (fun role -> not (List.mem role never_added))
               Representation.roles))
       ())
