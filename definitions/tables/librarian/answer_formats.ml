open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_answer_formats

let v =
  Author.table "librarian" "answer-formats" ~stamp
    {
      comment =
        "What the Librarian asks a model to answer in (LIBRARIAN.md § The \
         prompts): the JSON Schema of one element of the array a prompt asks \
         for. `formats` has one row for each prompt \
         definitions/tables/librarian/prompt_cases.ml's `elements` names, \
         named by it. Each `element` is the schema `elements` names for its \
         prompt (librarian/elements/) without its `$schema` and `$id`: a \
         provider is handed the schema's body, and nothing that names it, \
         written as it is here, member for member, but for OpenAI, whose form \
         of it is definitions/tables/inference/driver_cases.ml's.";
      formats =
        [
          {
            name = "score";
            about =
              "A score: a candidate's number as `candidate`, and how well it \
               answers the reference as `score`.";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:
                  [
                    ("candidate", Author.schema ~type_:[ Number ] ());
                    ("score", Author.schema ~type_:[ Number ] ());
                  ]
                ~required:[ "candidate"; "score" ]
                ~additional_properties:(Boolean_schema false) ();
          };
          {
            name = "reference-suggestions";
            about =
              "A suggestion of what to look at next for a reference, as \
               `suggestion`.";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:
                  [ ("suggestion", Author.schema ~type_:[ String ] ()) ]
                ~required:[ "suggestion" ]
                ~additional_properties:(Boolean_schema false) ();
          };
        ];
    }
