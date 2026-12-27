open Xynolog_protocol_schema

let v =
  Author.component "JobMade"
    (Author.schema
       ~description:
         "What was made for a job, by the record and by nobody's word. It has \
          no discriminant of its own: the job beside it says what it makes, \
          and the three share no member."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Annotations_made.v) ();
           Author.schema ~ref_:(Author.ref Resource_made.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_made.v) ();
         ]
       ())

(* The member that says it on the event of an end, which the Archivist fills
   in. *)
let on_event =
  ( "made",
    Author.schema ~ref_:(Author.ref v)
      ~description:
        "What was made for the job by then. The Archivist fills it in from the \
         record, whatever the command said. Absent when a job that makes a \
         resource or a text made none."
      () )
