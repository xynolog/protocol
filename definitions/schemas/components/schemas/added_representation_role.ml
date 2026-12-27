open Xynolog_protocol_schema

(* A resource has its display already, and AnchoredTextFields is what an upload
   states of an anchored text. *)
let elsewhere = [ "display"; "anchored-text" ]

let roles =
  List.filter (fun role -> not (List.mem role elsewhere)) Representation.roles

let v =
  Author.component "AddedRepresentationRole"
    (Author.schema
       ~description:
         "What a file added to a resource is for, as Representation's `rel` \
          says it. Never `display`: a resource has one, the file it was \
          created with. Never `anchored-text`: AnchoredTextFields is what an \
          upload states of one."
       ~type_:[ String ]
       ~enum:(Representation.roles_enum roles)
       ())
