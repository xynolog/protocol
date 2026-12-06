open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobEventKind"
    (Author.schema ~title:"JobEventKind"
       ~description:
         "What a delegation's event reports of its job (contract/JOBS.md): \
          created, the queue's naming of the job; progress; failed, a failure \
          the queue will try again; refused, a frame of the job's that was \
          refused; or complete, its completion."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "created";
           String_literal "progress";
           String_literal "failed";
           String_literal "refused";
           String_literal "complete";
         ]
       ())
