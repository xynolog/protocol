open Xynolog_protocol_schema

let v =
  Author.component "BodyOperation"
    (Author.schema
       ~description:
         "One change to an annotation's bodies: a body added, a body removed, \
          or one body replaced by another."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Body_operation_add.v) ();
           Author.schema ~ref_:(Author.ref Body_operation_remove.v) ();
           Author.schema ~ref_:(Author.ref Body_operation_replace.v) ();
         ]
       ())
