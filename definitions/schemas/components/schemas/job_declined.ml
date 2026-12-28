open Xynolog_protocol_schema

let v =
  Author.component "JobDeclined"
    (Author.schema
       ~description:
         "Result of a job that completed without doing its work because the \
          resource could not be read. Distinct from a failure: nothing went \
          wrong, there was simply no text to work with — an encrypted or \
          damaged PDF, a scan whose text could not be recognized, or a \
          document that yielded nothing. A job that was to add a resource's \
          anchored text completes so when there is none to add, and the \
          decline is added in its place. The reasons are the extraction \
          vocabulary the Smelter reports on `smelt:settled`, MINUS \
          `no-extractor`: a media type that can never yield text (a zip, an \
          image) is a bad request rather than a decline, so a worker asked to \
          detect over one throws and the job fails. Everything here is a \
          resource-specific outcome — the same media type would have succeeded \
          on a different document."
       ~type_:[ Object ]
       ~properties:
         [
           ( "declined",
             Author.schema
               ~description:
                 "Always true. It is what tells a decline from the result of a \
                  job that did its work, which never carries it."
               ~type_:[ Boolean ] ~enum:[ Bool_literal true ] () );
           ( "reason",
             Author.schema
               ~description:
                 "Why the resource could not be read. A CODE, not a sentence: \
                  the client owns the wording, so a browser renders it in the \
                  user's language and the CLI renders English terminal copy \
                  from the same value. A prose `message` composed server-side \
                  would be English everywhere."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "no-text-layer";
                   String_literal "encrypted";
                   String_literal "corrupt";
                   String_literal "too-large";
                   String_literal "language-not-taken";
                   String_literal "empty";
                 ]
               () );
           Anchored_text_fields.read_by_a_job;
         ]
       ~required:[ "declined"; "reason" ]
       ~additional_properties:(Boolean_schema false) ())
