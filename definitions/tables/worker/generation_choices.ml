open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_generation_choices

let v =
  Author.table "worker" "generation-choices" ~stamp
    {
      comment =
        "What a generation can be asked to make, and how it can be organized: \
         the values of GenerationJobRequest's `task` and `structure` a worker \
         has words of its own for (WORKER-SERVICE.md Y2), each with the label \
         a client offers it by. A client that offers them derives its choices \
         from here, in this order. Both stay strings: any other value goes to \
         the model as it is written. The words each value puts in the prompt \
         are definitions/tables/worker/prompt_cases.ml's, which has a yield \
         case stating each.";
      tasks =
        [
          {
            value = "resource";
            label = "Article";
            asks = "A concise, informative resource about the job's title.";
          };
          {
            value = "answer";
            label = "Answer";
            asks =
              "A direct, concise answer to the question the job's title is, \
               from the context.";
          };
          {
            value = "summary";
            label = "Summary";
            asks = "A concise summary of what the job's title names.";
          };
        ];
      unset_task = "resource";
      structures =
        [
          {
            value = "prose";
            label = "Prose";
            asks = "Flowing paragraphs, with no section headings.";
          };
          {
            value = "sections";
            label = "Sections";
            asks = "Titled sections of paragraphs.";
          };
          {
            value = "chat";
            label = "Chat transcript";
            asks = "Alternating turns, each labeled with its speaker.";
          };
        ];
    }
