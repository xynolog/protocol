open Schema

let v =
  Author.component "ErrorResponse"
    (Author.schema ~type_:[ Object ]
       ~description:
         "The body of every error the gateway answers, whatever the status and \
          whatever the route — including a path it does not serve."
       ~properties:
         [
           ( "error",
             Author.schema ~type_:[ String ]
               ~description:"What went wrong, in a sentence." () );
           ( "code",
             Author.schema ~type_:[ String ]
               ~description:
                 "A machine-readable class, when the route defines one."
               () );
           ( "hint",
             Author.schema ~type_:[ String ]
               ~description:
                 "What the caller can do about it, when there is something to \
                  say."
               () );
           ("details", Author.schema ());
         ]
       ~required:[ "error" ] ())
