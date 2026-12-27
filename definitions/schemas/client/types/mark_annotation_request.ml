open Xynolog_protocol_schema

(* One of the annotation's own members, as the message has it. *)
let own name =
  ( name,
    Author.schema
      ~ref_:(Author.ref_at Create_annotation_request.v ("/properties/" ^ name))
      () )

let v =
  Author.schema_file "client/types" "MarkAnnotationRequest"
    (Author.schema ~title:"MarkAnnotationRequest"
       ~description:
         "What writing an annotation is handed: the annotation, and the job it \
          is for, where it is for one. MarkCreateRequest is the message that \
          is sent of it, with the job beside the annotation and not in it."
       ~type_:[ Object ]
       ~properties:
         ([ own "motivation"; own "target"; own "body" ]
         @ Job_attempt.cited
             "The job this annotation is written for. Absent when it is \
              written on its writer's own account.")
       ~required:[ "target"; "motivation" ]
       ~additional_properties:(Boolean_schema false) ())
