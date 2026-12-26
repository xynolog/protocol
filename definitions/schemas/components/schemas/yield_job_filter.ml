open Xynolog_protocol_schema

let v =
  Author.component "YieldJobFilter"
    (Author.schema ~description:"`yield` jobs that yield one thing."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "yield" ] ()
           );
           ( "params",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [ ("yields", Author.schema ~ref_:(Author.ref Yielded.v) ()) ]
               ~required:[ "yields" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "jobType"; "params" ]
       ~additional_properties:(Boolean_schema false) ())
