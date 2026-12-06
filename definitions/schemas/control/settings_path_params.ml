open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "SettingsPathParams"
    (Author.schema ~title:"SettingsPathParams"
       ~description:"settings.path's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "document",
             Author.schema
               ~description:
                 "Whose document: the Browser's, the worker's, the issuer's or \
                  the vector store's."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "browser";
                   String_literal "worker";
                   String_literal "issuer";
                   String_literal "vectors";
                 ]
               () );
         ]
       ~required:[ "apiVersion"; "document" ]
       ~additional_properties:(Boolean_schema false) ())
