open Xynolog_protocol_schema

let v =
  Author.schema_file "conformance" "ConformanceFailure"
    (Author.schema
       ~description:
         "A failure as an SDK reports it to the suite \
          (conformance/sdk/README.md, \"The driver protocol\"): its code, the \
          status when a server stated one, and a job failure's class when it \
          has one; and the SDK's own words for it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema
               ~description:
                 "The SDK's code for it, from \
                  definitions/tables/errors/codes.ml."
               ~type_:[ String ] () );
           ( "status",
             Author.schema ~ref_:(Author.ref Http_status.v)
               ~description:"The HTTP status, when a server stated one." () );
           ( "failureClass",
             Author.schema
               ~ref_:(Author.ref Failure_class.v)
               ~description:"A job failure's class, when it has one." () );
           ( "detail",
             Author.schema
               ~description:
                 "The SDK's words, for a person; nothing compares it."
               ~type_:[ String ] () );
         ]
       ~required:[ "detail" ] ~additional_properties:(Boolean_schema false) ())
