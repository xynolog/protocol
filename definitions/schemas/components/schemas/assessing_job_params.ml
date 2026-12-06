open Xynolog_protocol_schema

let v =
  Author.component "AssessingJobParams"
    (Author.schema
       ~description:
         "What an assessing job takes: passages of the resource are marked, \
          each with an assessment the model writes."
       ~type_:[ Object ]
       ~properties:
         [
           ( "motivation",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "assessing" ]
               () );
           ( "instructions",
             Author.schema
               ~description:
                 "What to look for, in the caller's words. Added to the prompt."
               ~type_:[ String ] () );
           ( "tone",
             Author.schema
               ~description:"The stance the assessments are written from."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "analytical";
                   String_literal "critical";
                   String_literal "balanced";
                   String_literal "constructive";
                 ]
               () );
           ( "density",
             Author.schema
               ~description:
                 "How many annotations to aim for per 2000 words of the \
                  resource."
               ~type_:[ Number ] () );
           ( "language",
             Author.schema
               ~description:
                 "The language the annotations' own text is written in. BCP 47."
               ~type_:[ String ] () );
           ( "sourceLanguage",
             Author.schema
               ~description:"The language of the resource being read. BCP 47."
               ~type_:[ String ] () );
         ]
       ~required:[ "motivation" ] ~additional_properties:(Boolean_schema false)
       ())
