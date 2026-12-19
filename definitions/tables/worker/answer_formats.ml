open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_answer_formats

let v =
  Author.table "worker" "answer-formats" ~stamp
    {
      comment =
        "What a Worker service asks a model to answer in (WORKER-SERVICE.md § \
         The request, § The five kinds of mark job): the JSON Schema of one \
         element of the array a detection asks for. `formats` has one row for \
         each motivation a `mark` job takes (MarkJobParams), named by it, and \
         `count`, the count a linking job asks of each piece beside its \
         extraction. A request asks for an array of `element`: on an Ollama \
         engine as `format`, `{\"type\": \"array\", \"items\": <element>}` \
         (D1), and on an Anthropic one as `output_config`, `{\"format\": \
         {\"type\": \"json_schema\", \"schema\": {\"type\": \"array\", \
         \"items\": <element>}}}` (D20), the element written as it is here, \
         member for member. What a Google, an OpenAI or a Together engine is \
         sent of each (D23 to D25) is made of it in \
         definitions/tables/inference/driver_cases.ml's `requests`. A \
         generation (a `yield` job) asks for no format: its answer is the \
         document.";
      formats =
        [
          {
            name = "highlighting";
            about =
              "A highlight: the passage, and up to 64 characters before and \
               after it (K1).";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:
                  [
                    ("exact", Author.schema ~type_:[ String ] ());
                    ("prefix", Author.schema ~type_:[ String ] ());
                    ("suffix", Author.schema ~type_:[ String ] ());
                  ]
                ~required:[ "exact" ]
                ~additional_properties:(Boolean_schema false) ();
          };
          {
            name = "commenting";
            about =
              "A comment: the passage, the comment, and what stands before and \
               after (K2).";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:
                  [
                    ("exact", Author.schema ~type_:[ String ] ());
                    ("comment", Author.schema ~type_:[ String ] ());
                    ("prefix", Author.schema ~type_:[ String ] ());
                    ("suffix", Author.schema ~type_:[ String ] ());
                  ]
                ~required:[ "exact"; "comment" ]
                ~additional_properties:(Boolean_schema false) ();
          };
          {
            name = "assessing";
            about =
              "An assessment: the passage, the assessment, and what stands \
               before and after (K3).";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:
                  [
                    ("exact", Author.schema ~type_:[ String ] ());
                    ("assessment", Author.schema ~type_:[ String ] ());
                    ("prefix", Author.schema ~type_:[ String ] ());
                    ("suffix", Author.schema ~type_:[ String ] ());
                  ]
                ~required:[ "exact"; "assessment" ]
                ~additional_properties:(Boolean_schema false) ();
          };
          {
            name = "linking";
            about =
              "A mention: the passage, the entity type it is a mention of, and \
               what stands before and after (K4).";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:
                  [
                    ("exact", Author.schema ~type_:[ String ] ());
                    ("entityType", Author.schema ~type_:[ String ] ());
                    ("prefix", Author.schema ~type_:[ String ] ());
                    ("suffix", Author.schema ~type_:[ String ] ());
                  ]
                ~required:[ "exact"; "entityType" ]
                ~additional_properties:(Boolean_schema false) ();
          };
          {
            name = "tagging";
            about =
              "A passage of the category asked for, and what stands before and \
               after (K7).";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:
                  [
                    ("exact", Author.schema ~type_:[ String ] ());
                    ("prefix", Author.schema ~type_:[ String ] ());
                    ("suffix", Author.schema ~type_:[ String ] ());
                  ]
                ~required:[ "exact" ]
                ~additional_properties:(Boolean_schema false) ();
          };
          {
            name = "count";
            about =
              "The count a linking job asks of a piece beside its extraction: \
               how many mentions of the type it holds (K4). It states no \
               `minimum` and no `maximum`, which not every provider takes in a \
               schema: the Worker reads a whole number of 0 or more, and \
               anything else as no count (K6).";
            element =
              Author.schema ~type_:[ Object ]
                ~properties:[ ("count", Author.schema ~type_:[ Integer ] ()) ]
                ~required:[ "count" ]
                ~additional_properties:(Boolean_schema false) ();
          };
        ];
    }
