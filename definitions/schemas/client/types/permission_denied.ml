open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "PermissionDenied"
    (Author.schema ~title:"PermissionDenied"
       ~description:
         "A request was refused for lack of permission. What the session's \
          signals raise (definitions/tables/client/surface.ml's \
          `sessionSignals`)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "detail",
             Author.schema
               ~description:
                 "The refusal's own message, untranslated; null when it gave \
                  none."
               ~type_:[ String; Null ] () );
         ]
       ~required:[ "detail" ] ~additional_properties:(Boolean_schema false) ())
