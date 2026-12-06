open Xynolog_protocol_schema

let v =
  Author.component "MarkJobFilter"
    (Author.schema ~description:"`mark` jobs of one motivation."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "mark" ] ()
           );
           ( "params",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "motivation",
                     Author.schema ~ref_:(Author.ref Motivation.v) () );
                 ]
               ~required:[ "motivation" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "jobType"; "params" ]
       ~additional_properties:(Boolean_schema false) ())
