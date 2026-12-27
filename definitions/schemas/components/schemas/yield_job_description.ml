open Xynolog_protocol_schema

let yielding what =
  [
    ( "params",
      Author.schema
        ~properties:
          [ ("yields", Author.schema ~enum:[ String_literal what ] ()) ]
        () );
  ]

let v =
  Author.component "YieldJobDescription"
    (Author.schema
       ~description:
         "A `yield` job, which makes what its `params` say it `yields`. One \
          that yields an anchored text names the resource whose text it is, in \
          `resourceId`. One that yields a resource names none: it is about the \
          resource its context focuses on, which the Dispatcher reads from \
          `params.context.focus`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "yield" ] ()
           );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource whose anchored text is yielded. On a job that \
                  yields one, and on no other."
               () );
           ("params", Author.schema ~ref_:(Author.ref Yield_job_params.v) ());
         ]
       ~required:[ "jobType"; "params" ]
       ~one_of:
         [
           Author.schema
             ~properties:(yielding Job_yield.resource)
             ~not_:(Author.schema ~required:[ "resourceId" ] ())
             ();
           Author.schema
             ~properties:(yielding Job_yield.anchored_text)
             ~required:[ "resourceId" ] ();
         ]
       ~additional_properties:(Boolean_schema false) ())
