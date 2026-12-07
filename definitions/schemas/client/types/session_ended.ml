open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "SessionEnded"
    (Author.schema ~title:"SessionEnded"
       ~description:
         "A session ended, and why. What the session's signals raise \
          (definitions/tables/client/surface.ml's `sessionSignals`)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "reason",
             Author.schema
               ~ref_:(Author.ref Session_end_reason.v)
               ~description:"Why it ended." () );
         ]
       ~required:[ "reason" ] ~additional_properties:(Boolean_schema false) ())
