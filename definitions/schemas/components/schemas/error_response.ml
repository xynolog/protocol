open Xynolog_protocol_schema

let v =
  Author.component "ErrorResponse"
    (Author.schema
       ~description:
         "The body of every error the gateway answers, whatever the status and \
          whatever the route — including a path it does not serve."
       ~type_:[ Object ]
       ~properties:
         [
           ( "error",
             Author.schema ~description:"What went wrong, in a sentence."
               ~type_:[ String ] () );
           ( "code",
             Author.schema
               ~description:
                 "A machine-readable class, when the route defines one."
               ~type_:[ String ] () );
           ( "hint",
             Author.schema
               ~description:
                 "What the caller can do about it, when there is something to \
                  say."
               ~type_:[ String ] () );
           ("details", Author.schema ());
         ]
       ~required:[ "error" ] ())
