open Xynolog_protocol_schema

let v =
  Author.component "HighlightingJobParams"
    (Author.schema
       ~description:
         "What a highlighting job takes: passages of the resource worth a \
          reader's attention are marked, with no text of the job's own."
       ~type_:[ Object ]
       ~properties:
         [
           ( "motivation",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "highlighting" ]
               () );
           ( "instructions",
             Author.schema
               ~description:
                 "What to look for, in the caller's words. Added to the prompt."
               ~type_:[ String ] () );
           ( "density",
             Author.schema
               ~description:
                 "How many annotations to aim for per 2000 words of the \
                  resource."
               ~type_:[ Number ] () );
           ( "sourceLanguage",
             Author.schema
               ~description:"The language of the resource being read. BCP 47."
               ~type_:[ String ] () );
         ]
       ~required:[ "motivation" ] ~additional_properties:(Boolean_schema false)
       ())
