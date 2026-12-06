open Xynolog_protocol_schema

let v =
  Author.component "KbRead"
    (Author.schema
       ~description:
         "When a knowledge base last described itself, and what it said beyond \
          its name. A client shows it as current only while a session to the \
          knowledge base is live, and as of `at` otherwise."
       ~type_:[ Object ]
       ~properties:
         [
           ( "at",
             Author.schema ~description:"When the description arrived."
               ~type_:[ String ] ~format:Date_time () );
           ( "gitBranch",
             Author.schema
               ~description:
                 "The branch of the knowledge base's working tree then. Absent \
                  when the working tree was not a git checkout."
               ~type_:[ String ] () );
         ]
       ~required:[ "at" ] ())
