open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_prompt_cases
open Definitions_examples

(* The prompt of a commenting job that asks for nothing beyond its motivation,
   which [stated] adds nothing to. *)
let plain_commenting ~why ~name stated =
  Mark
    {
      why;
      name;
      params = `Assoc (("motivation", `String "commenting") :: stated);
      schema = None;
      asks = "commenting";
      about = None;
      piece =
        "Ada Lovelace published the first program in 1843 — a method for \
         computing Bernoulli numbers on the Analytical Engine.\n\n\
         Charles Babbage designed the engine in London, but it was never \
         built. Lovelace argued that the engine could manipulate symbols as \
         well as numbers; nobody tested that claim for a century.\n\n\
         The program was naïve by later standards, and London ignored it. \
         London was wrong.";
      prompt =
        "Identify passages in this text that would benefit from explanatory \
         comments.\n\
         For each passage, provide contextual information, clarification, or \
         background.\n\n\
         Guidelines:\n\
         - Select passages that reference technical terms, historical figures, \
         complex concepts, or unclear references\n\
         - Provide comments that ADD VALUE beyond restating the text\n\
         - Focus on explanation, background, or connections to other ideas\n\
         - Avoid obvious or trivial comments\n\
         - Keep comments concise (1-3 sentences typically)\n\
         - Aim for 3-8 comments per 2000 words (not too sparse or dense)\n\n\
         Text to analyze:\n\
         ---\n\
         Ada Lovelace published the first program in 1843 — a method for \
         computing Bernoulli numbers on the Analytical Engine.\n\n\
         Charles Babbage designed the engine in London, but it was never \
         built. Lovelace argued that the engine could manipulate symbols as \
         well as numbers; nobody tested that claim for a century.\n\n\
         The program was naïve by later standards, and London ignored it. \
         London was wrong.\n\
         ---\n\n\
         Return a JSON array of comments. Each comment should have:\n\
         - \"exact\": the exact text passage being commented on (quoted \
         verbatim from source)\n\
         - \"prefix\": up to 64 characters of text immediately before the \
         passage\n\
         - \"suffix\": up to 64 characters of text immediately after the passage\n\
         - \"comment\": your explanatory comment (1-3 sentences, provide \
         context/background/clarification)\n\n\
         Respond with a valid JSON array.\n\n\
         Example format:\n\
         [\n\
        \  {\"exact\": \"Ouranos\", \"prefix\": \"In the beginning, \", \
         \"suffix\": \" ruled the universe\", \"comment\": \"Ouranos (also \
         spelled Uranus) is the primordial Greek deity personifying the sky. \
         In Hesiod's Theogony, he is the son and husband of Gaia (Earth) and \
         father of the Titans.\"}\n\
         ]";
      requests =
        [
          Ollama
            {
              context_length = 8192;
              options = { num_predict = 5246; num_ctx = 5816; temperature = 0. };
            };
        ];
    }

let v =
  Author.table "worker" "prompt-cases" ~stamp
    {
      comment =
        "The prompts a Worker service sends a model, as every implementation \
         must write them (WORKER-SERVICE.md § The five kinds of mark job, § \
         Generation), each to the last character, and the requests it sends \
         each in. Every Worker service runs every case and fails on a \
         difference, in whatever language it is written. Add a case here \
         before changing an implementation. WHAT A CASE STATES. `name` names \
         the prompt. `job` is the kind of job that asks it, and `params` what \
         that job was created with: a `mark` job's MarkJobParams, a `yield` \
         job's GenerationJobParams. `repair` is what a generation asked again \
         hands back to its model (Y12): the source that did not compile, and \
         what the compiler said of it. `schema` is the tag schema the \
         Dispatcher hands a tagging job beside them (JobParams). `asks` is the \
         row of definitions/tables/worker/answer_formats.ml the answer is \
         asked for in; a generation asks for none. `about` is the one entity \
         type a linking prompt asks of (K4), or the one category a tagging \
         prompt does (K7). `piece` is the text the prompt carries: the job's \
         text, or the piece of it the chunk plan cut \
         (definitions/tables/worker/chunk_plan_cases.ml), or, for a \
         generation, what of its context it carries. `prompt` is the prompt: \
         lines are parted by a line feed, and it ends with no line feed. \
         `requests` is each request the prompt is sent in, by the provider of \
         the engine and what it reports of its model: on an Ollama engine, \
         `contextLength`, the window `/api/show` reports, and `options`, \
         exactly the `options` of the generation (D1, D3); on an Anthropic \
         engine, `maxInputTokens` and `maxOutputTokens`, what the Models API \
         reports, `maxTokens`, the request's `max_tokens` (D21), and `stream`, \
         whether it is asked for as a stream (Y9). The rest of each request is \
         D1's and D20's.";
      cases =
        [
          Mark
            {
              why =
                "a highlighting job that states nothing but its motivation, \
                 over the short text";
              name = "highlighting";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5284; num_ctx = 5785; temperature = 0. };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 10666;
                      stream = false;
                    };
                  Anthropic
                    {
                      max_input_tokens = 30000;
                      max_output_tokens = 20000;
                      max_tokens = 10666;
                      stream = false;
                    };
                  Anthropic
                    {
                      max_input_tokens = 8192;
                      max_output_tokens = 6000;
                      max_tokens = 6000;
                      stream = false;
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 4096;
                      max_tokens = 4096;
                      stream = false;
                    };
                ];
            };
          Mark
            {
              why =
                "a highlighting job with a density and the language of its text";
              name = "highlighting-dense";
              params =
                `Assoc
                  [
                    ("motivation", `String "highlighting");
                    ("density", `Int 5);
                    ("sourceLanguage", `String "de");
                  ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for approximately 5 highlights per 2000 words\n\n\
                 Source text language: German.\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5279; num_ctx = 5789; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "a highlighting job with instructions, which its prompt \
                 follows with its density";
              name = "highlighting-instructed";
              params =
                `Assoc
                  [
                    ("motivation", `String "highlighting");
                    ("instructions", `String "Highlight every date.");
                    ("density", `Int 2);
                    ("sourceLanguage", `String "en");
                  ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify passages in this text to highlight following these \
                 instructions:\n\n\
                 Highlight every date.\n\n\
                 Aim for approximately 2 highlights per 2000 words of text.\n\n\
                 Source text language: English.\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight must have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example:\n\
                 [\n\
                \  {\"exact\": \"revenue grew 45% year-over-year\", \
                 \"prefix\": \"In Q3 2024, \", \"suffix\": \", exceeding all \
                 forecasts.\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5352; num_ctx = 5731; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "a commenting job with instructions, a tone, a density and \
                 both languages";
              name = "commenting";
              params =
                `Assoc
                  [
                    ("motivation", `String "commenting");
                    ("instructions", `String "Explain who each person was.");
                    ("tone", `String "scholarly");
                    ("density", `Int 4);
                    ("language", `String "fr");
                    ("sourceLanguage", `String "en");
                  ];
              schema = None;
              asks = "commenting";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Add comments to passages in this text following these \
                 instructions:\n\n\
                 Explain who each person was. Use a scholarly tone.\n\n\
                 Aim for approximately 4 comments per 2000 words of text.\n\n\
                 Source text language: English.\n\n\
                 IMPORTANT: Write your comments in French.\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of comments. Each comment must have:\n\
                 - \"exact\": the exact text passage being commented on \
                 (quoted verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\
                 - \"comment\": your comment following the instructions above\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example:\n\
                 [\n\
                \  {\"exact\": \"the quarterly review meeting\", \"prefix\": \
                 \"We need to schedule \", \"suffix\": \" for next month.\", \
                 \"comment\": \"Who will lead this? Should we invite the \
                 external auditors?\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5320; num_ctx = 5756; temperature = 0. };
                    };
                ];
            };
          plain_commenting
            ~why:
              "a commenting job that states nothing but its motivation: it \
               asks for comments that explain"
            ~name:"commenting-plain" [];
          plain_commenting
            ~why:
              "a commenting job whose comments are to be in the English of \
               Britain: English is what a model writes in where it is told \
               nothing, so nothing is said of it, whatever more the tag says"
            ~name:"commenting-english"
            [ ("language", `String "en-GB") ];
          Mark
            {
              why =
                "a commenting job with a tone, a density and both languages, \
                 and no instructions: each language's tag says more than its \
                 code, and is said after the language's name";
              name = "commenting-toned";
              params =
                `Assoc
                  [
                    ("motivation", `String "commenting");
                    ("tone", `String "conversational");
                    ("density", `Int 6);
                    ("language", `String "pt-BR");
                    ("sourceLanguage", `String "zh-TW");
                  ];
              schema = None;
              asks = "commenting";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify passages in this text that would benefit from \
                 explanatory comments.\n\
                 For each passage, provide contextual information, \
                 clarification, or background.\n\n\
                 Tone: Use a conversational style in your comments.\n\n\
                 Guidelines:\n\
                 - Select passages that reference technical terms, historical \
                 figures, complex concepts, or unclear references\n\
                 - Provide comments that ADD VALUE beyond restating the text\n\
                 - Focus on explanation, background, or connections to other \
                 ideas\n\
                 - Avoid obvious or trivial comments\n\
                 - Keep comments concise (1-3 sentences typically)\n\
                 - Aim for approximately 6 comments per 2000 words\n\n\
                 Source text language: Chinese (zh-TW).\n\n\
                 IMPORTANT: Write your comments in Portuguese (pt-BR).\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of comments. Each comment should have:\n\
                 - \"exact\": the exact text passage being commented on \
                 (quoted verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\
                 - \"comment\": your explanatory comment (1-3 sentences, \
                 provide context/background/clarification)\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"Ouranos\", \"prefix\": \"In the beginning, \
                 \", \"suffix\": \" ruled the universe\", \"comment\": \
                 \"Ouranos (also spelled Uranus) is the primordial Greek deity \
                 personifying the sky. In Hesiod's Theogony, he is the son and \
                 husband of Gaia (Earth) and father of the Titans.\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5224; num_ctx = 5833; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "a commenting job over a text with characters outside the \
                 Basic Multilingual Plane, whose budget counts code points";
              name = "code-points-commenting";
              params = `Assoc [ ("motivation", `String "commenting") ];
              schema = None;
              asks = "commenting";
              about = None;
              piece =
                "📜 Ada Lovelace published the first program in 1843 — a method \
                 for computing the Bernoulli numbers 𝐵 on the Analytical \
                 Engine.\n\n\
                 Charles Babbage 🛠 designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.";
              prompt =
                "Identify passages in this text that would benefit from \
                 explanatory comments.\n\
                 For each passage, provide contextual information, \
                 clarification, or background.\n\n\
                 Guidelines:\n\
                 - Select passages that reference technical terms, historical \
                 figures, complex concepts, or unclear references\n\
                 - Provide comments that ADD VALUE beyond restating the text\n\
                 - Focus on explanation, background, or connections to other \
                 ideas\n\
                 - Avoid obvious or trivial comments\n\
                 - Keep comments concise (1-3 sentences typically)\n\
                 - Aim for 3-8 comments per 2000 words (not too sparse or \
                 dense)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 📜 Ada Lovelace published the first program in 1843 — a method \
                 for computing the Bernoulli numbers 𝐵 on the Analytical \
                 Engine.\n\n\
                 Charles Babbage 🛠 designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\
                 ---\n\n\
                 Return a JSON array of comments. Each comment should have:\n\
                 - \"exact\": the exact text passage being commented on \
                 (quoted verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\
                 - \"comment\": your explanatory comment (1-3 sentences, \
                 provide context/background/clarification)\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"Ouranos\", \"prefix\": \"In the beginning, \
                 \", \"suffix\": \" ruled the universe\", \"comment\": \
                 \"Ouranos (also spelled Uranus) is the primordial Greek deity \
                 personifying the sky. In Hesiod's Theogony, he is the son and \
                 husband of Gaia (Earth) and father of the Titans.\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5246; num_ctx = 5793; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why = "an assessing job with a tone and no instructions";
              name = "assessing";
              params =
                `Assoc
                  [
                    ("motivation", `String "assessing");
                    ("tone", `String "critical");
                  ];
              schema = None;
              asks = "assessing";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify passages in this text that merit critical assessment \
                 or evaluation.\n\
                 For each passage, provide analysis of its validity, strength, \
                 or implications.\n\n\
                 Tone: Use a critical style in your assessments.\n\n\
                 Guidelines:\n\
                 - Select passages containing claims, arguments, conclusions, \
                 or assertions\n\
                 - Assess evidence quality, logical soundness, or practical \
                 implications\n\
                 - Provide assessments that ADD INSIGHT beyond restating the \
                 text\n\
                 - Focus on passages where evaluation would help readers form \
                 judgments\n\
                 - Keep assessments concise yet substantive (1-3 sentences \
                 typically)\n\
                 - Aim for 2-6 assessments per 2000 words (focus on key \
                 passages)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of assessments. Each assessment should \
                 have:\n\
                 - \"exact\": the exact text passage being assessed (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\
                 - \"assessment\": your analytical assessment (1-3 sentences, \
                 evaluate validity/strength/implications)\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"AI will replace most jobs by 2030\", \
                 \"prefix\": \"Many experts predict that \", \"suffix\": \", \
                 fundamentally reshaping\", \"assessment\": \"This claim lacks \
                 nuance and supporting evidence. Employment patterns \
                 historically show job transformation rather than wholesale \
                 replacement. The timeline appears speculative without \
                 specific sector analysis.\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5219; num_ctx = 5838; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "an assessing job that states nothing but its motivation: it \
                 asks for assessments that evaluate";
              name = "assessing-plain";
              params = `Assoc [ ("motivation", `String "assessing") ];
              schema = None;
              asks = "assessing";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify passages in this text that merit critical assessment \
                 or evaluation.\n\
                 For each passage, provide analysis of its validity, strength, \
                 or implications.\n\n\
                 Guidelines:\n\
                 - Select passages containing claims, arguments, conclusions, \
                 or assertions\n\
                 - Assess evidence quality, logical soundness, or practical \
                 implications\n\
                 - Provide assessments that ADD INSIGHT beyond restating the \
                 text\n\
                 - Focus on passages where evaluation would help readers form \
                 judgments\n\
                 - Keep assessments concise yet substantive (1-3 sentences \
                 typically)\n\
                 - Aim for 2-6 assessments per 2000 words (focus on key \
                 passages)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of assessments. Each assessment should \
                 have:\n\
                 - \"exact\": the exact text passage being assessed (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\
                 - \"assessment\": your analytical assessment (1-3 sentences, \
                 evaluate validity/strength/implications)\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"AI will replace most jobs by 2030\", \
                 \"prefix\": \"Many experts predict that \", \"suffix\": \", \
                 fundamentally reshaping\", \"assessment\": \"This claim lacks \
                 nuance and supporting evidence. Employment patterns \
                 historically show job transformation rather than wholesale \
                 replacement. The timeline appears speculative without \
                 specific sector analysis.\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5227; num_ctx = 5830; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "an assessing job with instructions, a tone, a density and \
                 both languages";
              name = "assessing-instructed";
              params =
                `Assoc
                  [
                    ("motivation", `String "assessing");
                    ("instructions", `String "Judge the evidence.");
                    ("tone", `String "balanced");
                    ("density", `Int 3);
                    ("language", `String "ja");
                    ("sourceLanguage", `String "en");
                  ];
              schema = None;
              asks = "assessing";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Assess passages in this text following these instructions:\n\n\
                 Judge the evidence. Use a balanced tone.\n\n\
                 Aim for approximately 3 assessments per 2000 words of text.\n\n\
                 Source text language: English.\n\n\
                 IMPORTANT: Write your assessments in Japanese.\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of assessments. Each assessment must have:\n\
                 - \"exact\": the exact text passage being assessed (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\
                 - \"assessment\": your assessment following the instructions \
                 above\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example:\n\
                 [\n\
                \  {\"exact\": \"the quarterly revenue target\", \"prefix\": \
                 \"We established \", \"suffix\": \" for Q4 2024.\", \
                 \"assessment\": \"This target seems ambitious given market \
                 conditions. Consider revising based on recent trends.\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5315; num_ctx = 5760; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "the extraction a linking job asks of a piece for one entity \
                 type, names only";
              name = "linking-person";
              params =
                `Assoc
                  [
                    ("motivation", `String "linking");
                    ("entityTypes", `List [ `String "Person" ]);
                  ];
              schema = None;
              asks = "linking";
              about = Some "Person";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify entity references in the following text. Look for \
                 mentions of: Person.\n\n\
                 Find direct mentions only (names, proper nouns). Do not \
                 include pronouns or descriptive references.\n\n\
                 Text to analyze:\n\
                 \"\"\"\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 \"\"\"\n\n\
                 Respond with a JSON array of entities found. Each entity \
                 should have:\n\
                 - exact: the exact text span from the input (quoted verbatim \
                 — character-for-character)\n\
                 - entityType: one of the provided entity types\n\
                 - prefix: up to 64 characters of text immediately before the \
                 entity (used to disambiguate when the same text appears more \
                 than once)\n\
                 - suffix: up to 64 characters of text immediately after the \
                 entity (same purpose)\n\n\
                 If no entities are found, respond with an empty array [].\n\n\
                 Example output:\n\
                 [{\"exact\":\"Alice\",\"entityType\":\"Person\",\"prefix\":\"\",\"suffix\":\" \
                 went \
                 to\"},{\"exact\":\"Paris\",\"entityType\":\"Location\",\"prefix\":\"went \
                 to \",\"suffix\":\" yesterday\"}]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5318; num_ctx = 5758; temperature = 0. };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 10666;
                      stream = false;
                    };
                ];
            };
          Mark
            {
              why =
                "the extraction a linking job asks of a piece for another \
                 entity type";
              name = "linking-place";
              params =
                `Assoc
                  [
                    ("motivation", `String "linking");
                    ("entityTypes", `List [ `String "Place" ]);
                  ];
              schema = None;
              asks = "linking";
              about = Some "Place";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify entity references in the following text. Look for \
                 mentions of: Place.\n\n\
                 Find direct mentions only (names, proper nouns). Do not \
                 include pronouns or descriptive references.\n\n\
                 Text to analyze:\n\
                 \"\"\"\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 \"\"\"\n\n\
                 Respond with a JSON array of entities found. Each entity \
                 should have:\n\
                 - exact: the exact text span from the input (quoted verbatim \
                 — character-for-character)\n\
                 - entityType: one of the provided entity types\n\
                 - prefix: up to 64 characters of text immediately before the \
                 entity (used to disambiguate when the same text appears more \
                 than once)\n\
                 - suffix: up to 64 characters of text immediately after the \
                 entity (same purpose)\n\n\
                 If no entities are found, respond with an empty array [].\n\n\
                 Example output:\n\
                 [{\"exact\":\"Alice\",\"entityType\":\"Person\",\"prefix\":\"\",\"suffix\":\" \
                 went \
                 to\"},{\"exact\":\"Paris\",\"entityType\":\"Location\",\"prefix\":\"went \
                 to \",\"suffix\":\" yesterday\"}]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5318; num_ctx = 5758; temperature = 0. };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 10666;
                      stream = false;
                    };
                ];
            };
          Mark
            {
              why =
                "the extraction of a linking job that takes descriptive \
                 references, with the language of its text";
              name = "linking-descriptive";
              params =
                `Assoc
                  [
                    ("motivation", `String "linking");
                    ("entityTypes", `List [ `String "Person" ]);
                    ("includeDescriptiveReferences", `Bool true);
                    ("sourceLanguage", `String "en");
                  ];
              schema = None;
              asks = "linking";
              about = Some "Person";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Identify entity references in the following text. Look for \
                 mentions of: Person.\n\n\
                 Include both:\n\
                 - Direct mentions (names, proper nouns)\n\
                 - Descriptive references (substantive phrases that refer to \
                 entities)\n\n\
                 For descriptive references, include:\n\
                 - Definite descriptions: \"the Nobel laureate\", \"the tech \
                 giant\", \"the former president\"\n\
                 - Role-based references: \"the CEO\", \"the physicist\", \
                 \"the author\", \"the owner\", \"the contractor\"\n\
                 - Epithets with context: \"the Cupertino-based company\", \
                 \"the iPhone maker\"\n\
                 - References to entities even when identity is unknown or \
                 unspecified\n\n\
                 Do NOT include:\n\
                 - Simple pronouns alone: he, she, it, they, him, her, them\n\
                 - Generic determiners alone: this, that, these, those\n\
                 - Possessives without substance: his, her, their, its\n\n\
                 Examples:\n\
                 - For \"Marie Curie\", include \"the Nobel laureate\" and \
                 \"the physicist\" but NOT \"she\"\n\
                 - For an unknown person, include \"the owner\" or \"the \
                 contractor\" (role-based references count even when identity \
                 is unspecified)\n\n\
                 Source text language: English.\n\n\
                 Text to analyze:\n\
                 \"\"\"\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 \"\"\"\n\n\
                 Respond with a JSON array of entities found. Each entity \
                 should have:\n\
                 - exact: the exact text span from the input (quoted verbatim \
                 — character-for-character)\n\
                 - entityType: one of the provided entity types\n\
                 - prefix: up to 64 characters of text immediately before the \
                 entity (used to disambiguate when the same text appears more \
                 than once)\n\
                 - suffix: up to 64 characters of text immediately after the \
                 entity (same purpose)\n\n\
                 If no entities are found, respond with an empty array [].\n\n\
                 Example output:\n\
                 [{\"exact\":\"Alice\",\"entityType\":\"Person\",\"prefix\":\"\",\"suffix\":\" \
                 went \
                 to\"},{\"exact\":\"Paris\",\"entityType\":\"Location\",\"prefix\":\"went \
                 to \",\"suffix\":\" yesterday\"}]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5179; num_ctx = 5869; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "the count a linking job asks of the same piece beside its \
                 extraction, in the same words whatever the extraction was \
                 asked";
              name = "linking-person-count";
              params =
                `Assoc
                  [
                    ("motivation", `String "linking");
                    ("entityTypes", `List [ `String "Person" ]);
                  ];
              schema = None;
              asks = "count";
              about = Some "Person";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Count every mention of: Person in the following text. \
                 Repeated mentions of the same entity count separately. \
                 Respond with a JSON array of one object: [{\"count\": <the \
                 number>}].\n\n\
                 Text:\n\
                 \"\"\"\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 \"\"\"";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 32; num_ctx = 272; temperature = 0. };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 32;
                      stream = false;
                    };
                ];
            };
          Mark
            {
              why = "the count of another entity type";
              name = "linking-place-count";
              params =
                `Assoc
                  [
                    ("motivation", `String "linking");
                    ("entityTypes", `List [ `String "Place" ]);
                  ];
              schema = None;
              asks = "count";
              about = Some "Place";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "Count every mention of: Place in the following text. Repeated \
                 mentions of the same entity count separately. Respond with a \
                 JSON array of one object: [{\"count\": <the number>}].\n\n\
                 Text:\n\
                 \"\"\"\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 \"\"\"";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 32; num_ctx = 272; temperature = 0. };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 32;
                      stream = false;
                    };
                ];
            };
          Mark
            {
              why =
                "a tagging job of one category: its prompt states the schema \
                 and the category";
              name = "tagging-claim";
              params =
                `Assoc
                  [
                    ("motivation", `String "tagging");
                    ("schemaId", `String "argument");
                    ("categories", `List [ `String "Claim" ]);
                  ];
              schema =
                Some
                  (`Assoc
                     [
                       ("id", `String "argument");
                       ("name", `String "Argument");
                       ( "description",
                         `String
                           "What a text claims and what it offers in support" );
                       ("domain", `String "rhetoric");
                       ( "tags",
                         `List
                           [
                             `Assoc
                               [
                                 ("name", `String "Claim");
                                 ("description", `String "What the text asserts");
                                 ( "examples",
                                   `List [ `String "What is being asserted?" ]
                                 );
                               ];
                             `Assoc
                               [
                                 ("name", `String "Evidence");
                                 ( "description",
                                   `String "What supports the assertion" );
                                 ( "examples",
                                   `List
                                     [
                                       `String "What supports it?";
                                       `String "Is a source given?";
                                     ] );
                               ];
                           ] );
                     ]);
              asks = "tagging";
              about = Some "Claim";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "You are analyzing a text using the Argument framework.\n\n\
                 Schema: What a text claims and what it offers in support\n\
                 Domain: rhetoric\n\n\
                 Your task: Identify passages that serve the structural role \
                 of \"Claim\".\n\n\
                 Category: Claim\n\
                 Description: What the text asserts\n\
                 Key questions:\n\
                 - What is being asserted?\n\n\
                 Guidelines:\n\
                 - Focus on STRUCTURAL FUNCTION, not semantic content\n\
                 - A passage serves the \"Claim\" role if it performs this \
                 function in the document's structure\n\
                 - Look for passages that explicitly fulfill this role\n\
                 - Passages can be sentences, paragraphs, or sections\n\
                 - Aim for precision - only tag passages that clearly serve \
                 this structural role\n\
                 - Typical documents have 1-5 instances of each category (some \
                 may have 0)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of tags. Each tag should have:\n\
                 - \"exact\": the exact text passage (quoted verbatim from \
                 source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"What duty did the defendant owe?\", \
                 \"prefix\": \"The central question is: \", \"suffix\": \" \
                 This question must be\"},\n\
                \  {\"exact\": \"In tort law, a duty of care is established \
                 when...\", \"prefix\": \"Legal framework:\\n\", \"suffix\": \
                 \"\\n\\nApplying this standard\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5242; num_ctx = 5819; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why = "a tagging job of a category with several examples";
              name = "tagging-evidence";
              params =
                `Assoc
                  [
                    ("motivation", `String "tagging");
                    ("schemaId", `String "argument");
                    ("categories", `List [ `String "Evidence" ]);
                  ];
              schema =
                Some
                  (`Assoc
                     [
                       ("id", `String "argument");
                       ("name", `String "Argument");
                       ( "description",
                         `String
                           "What a text claims and what it offers in support" );
                       ("domain", `String "rhetoric");
                       ( "tags",
                         `List
                           [
                             `Assoc
                               [
                                 ("name", `String "Claim");
                                 ("description", `String "What the text asserts");
                                 ( "examples",
                                   `List [ `String "What is being asserted?" ]
                                 );
                               ];
                             `Assoc
                               [
                                 ("name", `String "Evidence");
                                 ( "description",
                                   `String "What supports the assertion" );
                                 ( "examples",
                                   `List
                                     [
                                       `String "What supports it?";
                                       `String "Is a source given?";
                                     ] );
                               ];
                           ] );
                     ]);
              asks = "tagging";
              about = Some "Evidence";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "You are analyzing a text using the Argument framework.\n\n\
                 Schema: What a text claims and what it offers in support\n\
                 Domain: rhetoric\n\n\
                 Your task: Identify passages that serve the structural role \
                 of \"Evidence\".\n\n\
                 Category: Evidence\n\
                 Description: What supports the assertion\n\
                 Key questions:\n\
                 - What supports it?\n\
                 - Is a source given?\n\n\
                 Guidelines:\n\
                 - Focus on STRUCTURAL FUNCTION, not semantic content\n\
                 - A passage serves the \"Evidence\" role if it performs this \
                 function in the document's structure\n\
                 - Look for passages that explicitly fulfill this role\n\
                 - Passages can be sentences, paragraphs, or sections\n\
                 - Aim for precision - only tag passages that clearly serve \
                 this structural role\n\
                 - Typical documents have 1-5 instances of each category (some \
                 may have 0)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of tags. Each tag should have:\n\
                 - \"exact\": the exact text passage (quoted verbatim from \
                 source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"What duty did the defendant owe?\", \
                 \"prefix\": \"The central question is: \", \"suffix\": \" \
                 This question must be\"},\n\
                \  {\"exact\": \"In tort law, a duty of care is established \
                 when...\", \"prefix\": \"Legal framework:\\n\", \"suffix\": \
                 \"\\n\\nApplying this standard\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5237; num_ctx = 5822; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why = "a tagging job with the language of its text";
              name = "tagging-language";
              params =
                `Assoc
                  [
                    ("motivation", `String "tagging");
                    ("schemaId", `String "argument");
                    ("categories", `List [ `String "Claim" ]);
                    ("sourceLanguage", `String "en");
                  ];
              schema =
                Some
                  (`Assoc
                     [
                       ("id", `String "argument");
                       ("name", `String "Argument");
                       ( "description",
                         `String
                           "What a text claims and what it offers in support" );
                       ("domain", `String "rhetoric");
                       ( "tags",
                         `List
                           [
                             `Assoc
                               [
                                 ("name", `String "Claim");
                                 ("description", `String "What the text asserts");
                                 ( "examples",
                                   `List [ `String "What is being asserted?" ]
                                 );
                               ];
                             `Assoc
                               [
                                 ("name", `String "Evidence");
                                 ( "description",
                                   `String "What supports the assertion" );
                                 ( "examples",
                                   `List
                                     [
                                       `String "What supports it?";
                                       `String "Is a source given?";
                                     ] );
                               ];
                           ] );
                     ]);
              asks = "tagging";
              about = Some "Claim";
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.";
              prompt =
                "You are analyzing a text using the Argument framework.\n\n\
                 Schema: What a text claims and what it offers in support\n\
                 Domain: rhetoric\n\n\
                 Your task: Identify passages that serve the structural role \
                 of \"Claim\".\n\n\
                 Category: Claim\n\
                 Description: What the text asserts\n\
                 Key questions:\n\
                 - What is being asserted?\n\n\
                 Guidelines:\n\
                 - Focus on STRUCTURAL FUNCTION, not semantic content\n\
                 - A passage serves the \"Claim\" role if it performs this \
                 function in the document's structure\n\
                 - Look for passages that explicitly fulfill this role\n\
                 - Passages can be sentences, paragraphs, or sections\n\
                 - Aim for precision - only tag passages that clearly serve \
                 this structural role\n\
                 - Typical documents have 1-5 instances of each category (some \
                 may have 0)\n\n\
                 Source text language: English.\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\
                 ---\n\n\
                 Return a JSON array of tags. Each tag should have:\n\
                 - \"exact\": the exact text passage (quoted verbatim from \
                 source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"What duty did the defendant owe?\", \
                 \"prefix\": \"The central question is: \", \"suffix\": \" \
                 This question must be\"},\n\
                \  {\"exact\": \"In tort law, a duty of care is established \
                 when...\", \"prefix\": \"Legal framework:\\n\", \"suffix\": \
                 \"\\n\\nApplying this standard\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5237; num_ctx = 5823; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 1 of 4 of the long text, cut at paragraph ends with an \
                 overlap, for a model whose window cuts it";
              name = "chunks-1";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Paragraph 1, sentence 1: the survey party recorded marker 101 \
                 beside the Rhône. Paragraph 1, sentence 2: the survey party \
                 recorded marker 102 beside the Rhône. Paragraph 1, sentence \
                 3: the survey party recorded marker 103 beside the Rhône. \
                 Paragraph 1, sentence 4: the survey party recorded marker 104 \
                 beside the Rhône. Paragraph 1, sentence 5: the survey party \
                 recorded marker 105 beside the Rhône. Paragraph 1, sentence \
                 6: the survey party recorded marker 106 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party recorded marker 201 \
                 beside the Rhône. Paragraph 2, sentence 2: the survey party \
                 recorded marker 202 beside the Rhône. Paragraph 2, sentence \
                 3: the survey party recorded marker 203 beside the Rhône. \
                 Paragraph 2, sentence 4: the survey party recorded marker 204 \
                 beside the Rhône. Paragraph 2, sentence 5: the survey party \
                 recorded marker 205 beside the Rhône. Paragraph 2, sentence \
                 6: the survey party recorded marker 206 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Paragraph 1, sentence 1: the survey party recorded marker 101 \
                 beside the Rhône. Paragraph 1, sentence 2: the survey party \
                 recorded marker 102 beside the Rhône. Paragraph 1, sentence \
                 3: the survey party recorded marker 103 beside the Rhône. \
                 Paragraph 1, sentence 4: the survey party recorded marker 104 \
                 beside the Rhône. Paragraph 1, sentence 5: the survey party \
                 recorded marker 105 beside the Rhône. Paragraph 1, sentence \
                 6: the survey party recorded marker 106 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party recorded marker 201 \
                 beside the Rhône. Paragraph 2, sentence 2: the survey party \
                 recorded marker 202 beside the Rhône. Paragraph 2, sentence \
                 3: the survey party recorded marker 203 beside the Rhône. \
                 Paragraph 2, sentence 4: the survey party recorded marker 204 \
                 beside the Rhône. Paragraph 2, sentence 5: the survey party \
                 recorded marker 205 beside the Rhône. Paragraph 2, sentence \
                 6: the survey party recorded marker 206 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 2 of 4 of the long text, cut at paragraph ends with an \
                 overlap, for a model whose window cuts it";
              name = "chunks-2";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 2, sentence 4: the survey party \
                 recorded marker 204 beside the Rhône. Paragraph 2, sentence \
                 5: the survey party recorded marker 205 beside the Rhône. \
                 Paragraph 2, sentence 6: the survey party recorded marker 206 \
                 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party recorded marker 301 \
                 beside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône. Paragraph 3, sentence 5: the survey party \
                 recorded marker 305 beside the Rhône. Paragraph 3, sentence \
                 6: the survey party recorded marker 306 beside the Rhône.\n\n\
                 Paragraph 4, sentence 1: the survey party recorded marker 401 \
                 beside the Rhône. Paragraph 4, sentence 2: the survey party \
                 recorded marker 402 beside the Rhône. Paragraph 4, sentence \
                 3: the survey party recorded marker 403 beside the Rhône. \
                 Paragraph 4, sentence 4: the survey party recorded marker 404 \
                 beside the Rhône. Paragraph 4, sentence 5: the survey party \
                 recorded marker 405 beside the Rhône. Paragraph 4, sentence \
                 6: the survey party recorded marker 406 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 2, sentence 4: the survey party \
                 recorded marker 204 beside the Rhône. Paragraph 2, sentence \
                 5: the survey party recorded marker 205 beside the Rhône. \
                 Paragraph 2, sentence 6: the survey party recorded marker 206 \
                 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party recorded marker 301 \
                 beside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône. Paragraph 3, sentence 5: the survey party \
                 recorded marker 305 beside the Rhône. Paragraph 3, sentence \
                 6: the survey party recorded marker 306 beside the Rhône.\n\n\
                 Paragraph 4, sentence 1: the survey party recorded marker 401 \
                 beside the Rhône. Paragraph 4, sentence 2: the survey party \
                 recorded marker 402 beside the Rhône. Paragraph 4, sentence \
                 3: the survey party recorded marker 403 beside the Rhône. \
                 Paragraph 4, sentence 4: the survey party recorded marker 404 \
                 beside the Rhône. Paragraph 4, sentence 5: the survey party \
                 recorded marker 405 beside the Rhône. Paragraph 4, sentence \
                 6: the survey party recorded marker 406 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 3 of 4 of the long text, cut at paragraph ends with an \
                 overlap, for a model whose window cuts it";
              name = "chunks-3";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 4, sentence 4: the survey party \
                 recorded marker 404 beside the Rhône. Paragraph 4, sentence \
                 5: the survey party recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party recorded marker 406 \
                 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party recorded marker 501 \
                 beside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône. Paragraph 5, sentence 5: the survey party \
                 recorded marker 505 beside the Rhône. Paragraph 5, sentence \
                 6: the survey party recorded marker 506 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party recorded marker 601 \
                 beside the Rhône. Paragraph 6, sentence 2: the survey party \
                 recorded marker 602 beside the Rhône. Paragraph 6, sentence \
                 3: the survey party recorded marker 603 beside the Rhône. \
                 Paragraph 6, sentence 4: the survey party recorded marker 604 \
                 beside the Rhône. Paragraph 6, sentence 5: the survey party \
                 recorded marker 605 beside the Rhône. Paragraph 6, sentence \
                 6: the survey party recorded marker 606 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 4, sentence 4: the survey party \
                 recorded marker 404 beside the Rhône. Paragraph 4, sentence \
                 5: the survey party recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party recorded marker 406 \
                 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party recorded marker 501 \
                 beside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône. Paragraph 5, sentence 5: the survey party \
                 recorded marker 505 beside the Rhône. Paragraph 5, sentence \
                 6: the survey party recorded marker 506 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party recorded marker 601 \
                 beside the Rhône. Paragraph 6, sentence 2: the survey party \
                 recorded marker 602 beside the Rhône. Paragraph 6, sentence \
                 3: the survey party recorded marker 603 beside the Rhône. \
                 Paragraph 6, sentence 4: the survey party recorded marker 604 \
                 beside the Rhône. Paragraph 6, sentence 5: the survey party \
                 recorded marker 605 beside the Rhône. Paragraph 6, sentence \
                 6: the survey party recorded marker 606 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 4 of 4 of the long text, cut at paragraph ends with an \
                 overlap, for a model whose window cuts it";
              name = "chunks-4";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 6, sentence 4: the survey party \
                 recorded marker 604 beside the Rhône. Paragraph 6, sentence \
                 5: the survey party recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party recorded marker 606 \
                 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party recorded marker 701 \
                 beside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône. Paragraph 7, sentence 5: the survey party \
                 recorded marker 705 beside the Rhône. Paragraph 7, sentence \
                 6: the survey party recorded marker 706 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party recorded marker 801 \
                 beside the Rhône. Paragraph 8, sentence 2: the survey party \
                 recorded marker 802 beside the Rhône. Paragraph 8, sentence \
                 3: the survey party recorded marker 803 beside the Rhône. \
                 Paragraph 8, sentence 4: the survey party recorded marker 804 \
                 beside the Rhône. Paragraph 8, sentence 5: the survey party \
                 recorded marker 805 beside the Rhône. Paragraph 8, sentence \
                 6: the survey party recorded marker 806 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 6, sentence 4: the survey party \
                 recorded marker 604 beside the Rhône. Paragraph 6, sentence \
                 5: the survey party recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party recorded marker 606 \
                 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party recorded marker 701 \
                 beside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône. Paragraph 7, sentence 5: the survey party \
                 recorded marker 705 beside the Rhône. Paragraph 7, sentence \
                 6: the survey party recorded marker 706 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party recorded marker 801 \
                 beside the Rhône. Paragraph 8, sentence 2: the survey party \
                 recorded marker 802 beside the Rhône. Paragraph 8, sentence \
                 3: the survey party recorded marker 803 beside the Rhône. \
                 Paragraph 8, sentence 4: the survey party recorded marker 804 \
                 beside the Rhône. Paragraph 8, sentence 5: the survey party \
                 recorded marker 805 beside the Rhône. Paragraph 8, sentence \
                 6: the survey party recorded marker 806 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 1 of 4 of a long text with characters outside the Basic \
                 Multilingual Plane, cut by code points";
              name = "code-points-1";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Field notes of the Rhône survey 🧭, kept by the clerk 𝒞 of the \
                 second party. The clerk kept a tally of the chains measured: \
                 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 \
                 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸.\n\n\
                 Paragraph 1, sentence 1: the survey party 🧭 recorded marker \
                 101 beside the Rhône. Paragraph 1, sentence 2: the survey \
                 party 🧭 recorded marker 102 beside the Rhône. Paragraph 1, \
                 sentence 3: the survey party 🧭 recorded marker 103 beside the \
                 Rhône. Paragraph 1, sentence 4: the survey party 🧭 recorded \
                 marker 104 beside the Rhône. Paragraph 1, sentence 5: the \
                 survey party 🧭 recorded marker 105 beside the Rhône. \
                 Paragraph 1, sentence 6: the survey party 🧭 recorded marker \
                 106 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party 🧭 recorded marker \
                 201 beside the Rhône. Paragraph 2, sentence 2: the survey \
                 party 🧭 recorded marker 202 beside the Rhône. Paragraph 2, \
                 sentence 3: the survey party 🧭 recorded marker 203 beside the \
                 Rhône. Paragraph 2, sentence 4: the survey party 🧭 recorded \
                 marker 204 beside the Rhône. Paragraph 2, sentence 5: the \
                 survey party 🧭 recorded marker 205 beside the Rhône. \
                 Paragraph 2, sentence 6: the survey party 🧭 recorded marker \
                 206 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Field notes of the Rhône survey 🧭, kept by the clerk 𝒞 of the \
                 second party. The clerk kept a tally of the chains measured: \
                 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸 \
                 𝍷𝍷𝍷𝍷𝍸 𝍷𝍷𝍷𝍷𝍸.\n\n\
                 Paragraph 1, sentence 1: the survey party 🧭 recorded marker \
                 101 beside the Rhône. Paragraph 1, sentence 2: the survey \
                 party 🧭 recorded marker 102 beside the Rhône. Paragraph 1, \
                 sentence 3: the survey party 🧭 recorded marker 103 beside the \
                 Rhône. Paragraph 1, sentence 4: the survey party 🧭 recorded \
                 marker 104 beside the Rhône. Paragraph 1, sentence 5: the \
                 survey party 🧭 recorded marker 105 beside the Rhône. \
                 Paragraph 1, sentence 6: the survey party 🧭 recorded marker \
                 106 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party 🧭 recorded marker \
                 201 beside the Rhône. Paragraph 2, sentence 2: the survey \
                 party 🧭 recorded marker 202 beside the Rhône. Paragraph 2, \
                 sentence 3: the survey party 🧭 recorded marker 203 beside the \
                 Rhône. Paragraph 2, sentence 4: the survey party 🧭 recorded \
                 marker 204 beside the Rhône. Paragraph 2, sentence 5: the \
                 survey party 🧭 recorded marker 205 beside the Rhône. \
                 Paragraph 2, sentence 6: the survey party 🧭 recorded marker \
                 206 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 2 of 4 of a long text with characters outside the Basic \
                 Multilingual Plane, cut by code points";
              name = "code-points-2";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "the Rhône. Paragraph 2, sentence 4: the survey party 🧭 \
                 recorded marker 204 beside the Rhône. Paragraph 2, sentence \
                 5: the survey party 🧭 recorded marker 205 beside the Rhône. \
                 Paragraph 2, sentence 6: the survey party 🧭 recorded marker \
                 206 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party 🧭 recorded marker \
                 301 beside the Rhône. Paragraph 3, sentence 2: the survey \
                 party 🧭 recorded marker 302 beside the Rhône. Paragraph 3, \
                 sentence 3: the survey party 🧭 recorded marker 303 beside the \
                 Rhône. Paragraph 3, sentence 4: the survey party 🧭 recorded \
                 marker 304 beside the Rhône. Paragraph 3, sentence 5: the \
                 survey party 🧭 recorded marker 305 beside the Rhône. \
                 Paragraph 3, sentence 6: the survey party 🧭 recorded marker \
                 306 beside the Rhône.\n\n\
                 Paragraph 4, sentence 1: the survey party 🧭 recorded marker \
                 401 beside the Rhône. Paragraph 4, sentence 2: the survey \
                 party 🧭 recorded marker 402 beside the Rhône. Paragraph 4, \
                 sentence 3: the survey party 🧭 recorded marker 403 beside the \
                 Rhône. Paragraph 4, sentence 4: the survey party 🧭 recorded \
                 marker 404 beside the Rhône. Paragraph 4, sentence 5: the \
                 survey party 🧭 recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party 🧭 recorded marker \
                 406 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 the Rhône. Paragraph 2, sentence 4: the survey party 🧭 \
                 recorded marker 204 beside the Rhône. Paragraph 2, sentence \
                 5: the survey party 🧭 recorded marker 205 beside the Rhône. \
                 Paragraph 2, sentence 6: the survey party 🧭 recorded marker \
                 206 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party 🧭 recorded marker \
                 301 beside the Rhône. Paragraph 3, sentence 2: the survey \
                 party 🧭 recorded marker 302 beside the Rhône. Paragraph 3, \
                 sentence 3: the survey party 🧭 recorded marker 303 beside the \
                 Rhône. Paragraph 3, sentence 4: the survey party 🧭 recorded \
                 marker 304 beside the Rhône. Paragraph 3, sentence 5: the \
                 survey party 🧭 recorded marker 305 beside the Rhône. \
                 Paragraph 3, sentence 6: the survey party 🧭 recorded marker \
                 306 beside the Rhône.\n\n\
                 Paragraph 4, sentence 1: the survey party 🧭 recorded marker \
                 401 beside the Rhône. Paragraph 4, sentence 2: the survey \
                 party 🧭 recorded marker 402 beside the Rhône. Paragraph 4, \
                 sentence 3: the survey party 🧭 recorded marker 403 beside the \
                 Rhône. Paragraph 4, sentence 4: the survey party 🧭 recorded \
                 marker 404 beside the Rhône. Paragraph 4, sentence 5: the \
                 survey party 🧭 recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party 🧭 recorded marker \
                 406 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 3 of 4 of a long text with characters outside the Basic \
                 Multilingual Plane, cut by code points";
              name = "code-points-3";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "the Rhône. Paragraph 4, sentence 4: the survey party 🧭 \
                 recorded marker 404 beside the Rhône. Paragraph 4, sentence \
                 5: the survey party 🧭 recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party 🧭 recorded marker \
                 406 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party 🧭 recorded marker \
                 501 beside the Rhône. Paragraph 5, sentence 2: the survey \
                 party 🧭 recorded marker 502 beside the Rhône. Paragraph 5, \
                 sentence 3: the survey party 🧭 recorded marker 503 beside the \
                 Rhône. Paragraph 5, sentence 4: the survey party 🧭 recorded \
                 marker 504 beside the Rhône. Paragraph 5, sentence 5: the \
                 survey party 🧭 recorded marker 505 beside the Rhône. \
                 Paragraph 5, sentence 6: the survey party 🧭 recorded marker \
                 506 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party 🧭 recorded marker \
                 601 beside the Rhône. Paragraph 6, sentence 2: the survey \
                 party 🧭 recorded marker 602 beside the Rhône. Paragraph 6, \
                 sentence 3: the survey party 🧭 recorded marker 603 beside the \
                 Rhône. Paragraph 6, sentence 4: the survey party 🧭 recorded \
                 marker 604 beside the Rhône. Paragraph 6, sentence 5: the \
                 survey party 🧭 recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party 🧭 recorded marker \
                 606 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 the Rhône. Paragraph 4, sentence 4: the survey party 🧭 \
                 recorded marker 404 beside the Rhône. Paragraph 4, sentence \
                 5: the survey party 🧭 recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party 🧭 recorded marker \
                 406 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party 🧭 recorded marker \
                 501 beside the Rhône. Paragraph 5, sentence 2: the survey \
                 party 🧭 recorded marker 502 beside the Rhône. Paragraph 5, \
                 sentence 3: the survey party 🧭 recorded marker 503 beside the \
                 Rhône. Paragraph 5, sentence 4: the survey party 🧭 recorded \
                 marker 504 beside the Rhône. Paragraph 5, sentence 5: the \
                 survey party 🧭 recorded marker 505 beside the Rhône. \
                 Paragraph 5, sentence 6: the survey party 🧭 recorded marker \
                 506 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party 🧭 recorded marker \
                 601 beside the Rhône. Paragraph 6, sentence 2: the survey \
                 party 🧭 recorded marker 602 beside the Rhône. Paragraph 6, \
                 sentence 3: the survey party 🧭 recorded marker 603 beside the \
                 Rhône. Paragraph 6, sentence 4: the survey party 🧭 recorded \
                 marker 604 beside the Rhône. Paragraph 6, sentence 5: the \
                 survey party 🧭 recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party 🧭 recorded marker \
                 606 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 4 of 4 of a long text with characters outside the Basic \
                 Multilingual Plane, cut by code points";
              name = "code-points-4";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "the Rhône. Paragraph 6, sentence 4: the survey party 🧭 \
                 recorded marker 604 beside the Rhône. Paragraph 6, sentence \
                 5: the survey party 🧭 recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party 🧭 recorded marker \
                 606 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party 🧭 recorded marker \
                 701 beside the Rhône. Paragraph 7, sentence 2: the survey \
                 party 🧭 recorded marker 702 beside the Rhône. Paragraph 7, \
                 sentence 3: the survey party 🧭 recorded marker 703 beside the \
                 Rhône. Paragraph 7, sentence 4: the survey party 🧭 recorded \
                 marker 704 beside the Rhône. Paragraph 7, sentence 5: the \
                 survey party 🧭 recorded marker 705 beside the Rhône. \
                 Paragraph 7, sentence 6: the survey party 🧭 recorded marker \
                 706 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party 🧭 recorded marker \
                 801 beside the Rhône. Paragraph 8, sentence 2: the survey \
                 party 🧭 recorded marker 802 beside the Rhône. Paragraph 8, \
                 sentence 3: the survey party 🧭 recorded marker 803 beside the \
                 Rhône. Paragraph 8, sentence 4: the survey party 🧭 recorded \
                 marker 804 beside the Rhône. Paragraph 8, sentence 5: the \
                 survey party 🧭 recorded marker 805 beside the Rhône. \
                 Paragraph 8, sentence 6: the survey party 🧭 recorded marker \
                 806 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 the Rhône. Paragraph 6, sentence 4: the survey party 🧭 \
                 recorded marker 604 beside the Rhône. Paragraph 6, sentence \
                 5: the survey party 🧭 recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party 🧭 recorded marker \
                 606 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party 🧭 recorded marker \
                 701 beside the Rhône. Paragraph 7, sentence 2: the survey \
                 party 🧭 recorded marker 702 beside the Rhône. Paragraph 7, \
                 sentence 3: the survey party 🧭 recorded marker 703 beside the \
                 Rhône. Paragraph 7, sentence 4: the survey party 🧭 recorded \
                 marker 704 beside the Rhône. Paragraph 7, sentence 5: the \
                 survey party 🧭 recorded marker 705 beside the Rhône. \
                 Paragraph 7, sentence 6: the survey party 🧭 recorded marker \
                 706 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party 🧭 recorded marker \
                 801 beside the Rhône. Paragraph 8, sentence 2: the survey \
                 party 🧭 recorded marker 802 beside the Rhône. Paragraph 8, \
                 sentence 3: the survey party 🧭 recorded marker 803 beside the \
                 Rhône. Paragraph 8, sentence 4: the survey party 🧭 recorded \
                 marker 804 beside the Rhône. Paragraph 8, sentence 5: the \
                 survey party 🧭 recorded marker 805 beside the Rhône. \
                 Paragraph 8, sentence 6: the survey party 🧭 recorded marker \
                 806 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "the first piece of the long text, whose answer the model was \
                 cut off in";
              name = "halved-first";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Paragraph 1, sentence 1: the survey party recorded marker 101 \
                 beside the Rhône. Paragraph 1, sentence 2: the survey party \
                 recorded marker 102 beside the Rhône. Paragraph 1, sentence \
                 3: the survey party recorded marker 103 beside the Rhône. \
                 Paragraph 1, sentence 4: the survey party recorded marker 104 \
                 beside the Rhône. Paragraph 1, sentence 5: the survey party \
                 recorded marker 105 beside the Rhône. Paragraph 1, sentence \
                 6: the survey party recorded marker 106 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party recorded marker 201 \
                 beside the Rhône. Paragraph 2, sentence 2: the survey party \
                 recorded marker 202 beside the Rhône. Paragraph 2, sentence \
                 3: the survey party recorded marker 203 beside the Rhône. \
                 Paragraph 2, sentence 4: the survey party recorded marker 204 \
                 beside the Rhône. Paragraph 2, sentence 5: the survey party \
                 recorded marker 205 beside the Rhône. Paragraph 2, sentence \
                 6: the survey party recorded marker 206 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party recorded marker 301 \
                 beside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône. Paragraph 3, sentence 5: the survey party \
                 recorded marker 305 beside the Rhône. Paragraph 3, sentence \
                 6: the survey party recorded marker 306 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Paragraph 1, sentence 1: the survey party recorded marker 101 \
                 beside the Rhône. Paragraph 1, sentence 2: the survey party \
                 recorded marker 102 beside the Rhône. Paragraph 1, sentence \
                 3: the survey party recorded marker 103 beside the Rhône. \
                 Paragraph 1, sentence 4: the survey party recorded marker 104 \
                 beside the Rhône. Paragraph 1, sentence 5: the survey party \
                 recorded marker 105 beside the Rhône. Paragraph 1, sentence \
                 6: the survey party recorded marker 106 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party recorded marker 201 \
                 beside the Rhône. Paragraph 2, sentence 2: the survey party \
                 recorded marker 202 beside the Rhône. Paragraph 2, sentence \
                 3: the survey party recorded marker 203 beside the Rhône. \
                 Paragraph 2, sentence 4: the survey party recorded marker 204 \
                 beside the Rhône. Paragraph 2, sentence 5: the survey party \
                 recorded marker 205 beside the Rhône. Paragraph 2, sentence \
                 6: the survey party recorded marker 206 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party recorded marker 301 \
                 beside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône. Paragraph 3, sentence 5: the survey party \
                 recorded marker 305 beside the Rhône. Paragraph 3, sentence \
                 6: the survey party recorded marker 306 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1467; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 1 of the cut-off piece asked again in pieces of half \
                 its size";
              name = "halved-half-1";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Paragraph 1, sentence 1: the survey party recorded marker 101 \
                 beside the Rhône. Paragraph 1, sentence 2: the survey party \
                 recorded marker 102 beside the Rhône. Paragraph 1, sentence \
                 3: the survey party recorded marker 103 beside the Rhône. \
                 Paragraph 1, sentence 4: the survey party recorded marker 104 \
                 beside the Rhône. Paragraph 1, sentence 5: the survey party \
                 recorded marker 105 beside the Rhône. Paragraph 1, sentence \
                 6: the survey party recorded marker 106 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Paragraph 1, sentence 1: the survey party recorded marker 101 \
                 beside the Rhône. Paragraph 1, sentence 2: the survey party \
                 recorded marker 102 beside the Rhône. Paragraph 1, sentence \
                 3: the survey party recorded marker 103 beside the Rhône. \
                 Paragraph 1, sentence 4: the survey party recorded marker 104 \
                 beside the Rhône. Paragraph 1, sentence 5: the survey party \
                 recorded marker 105 beside the Rhône. Paragraph 1, sentence \
                 6: the survey party recorded marker 106 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1329; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 2 of the cut-off piece asked again in pieces of half \
                 its size";
              name = "halved-half-2";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 1, sentence 4: the survey party \
                 recorded marker 104 beside the Rhône. Paragraph 1, sentence \
                 5: the survey party recorded marker 105 beside the Rhône. \
                 Paragraph 1, sentence 6: the survey party recorded marker 106 \
                 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party recorded marker 201 \
                 beside the Rhône. Paragraph 2, sentence 2: the survey party \
                 recorded marker 202 beside the Rhône. Paragraph 2, sentence \
                 3: the survey party recorded marker 203 beside the Rhône. \
                 Paragraph 2, sentence 4: the survey party recorded marker 204 \
                 beside the Rhône. Paragraph 2, sentence 5: the survey party \
                 recorded marker 205 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 1, sentence 4: the survey party \
                 recorded marker 104 beside the Rhône. Paragraph 1, sentence \
                 5: the survey party recorded marker 105 beside the Rhône. \
                 Paragraph 1, sentence 6: the survey party recorded marker 106 \
                 beside the Rhône.\n\n\
                 Paragraph 2, sentence 1: the survey party recorded marker 201 \
                 beside the Rhône. Paragraph 2, sentence 2: the survey party \
                 recorded marker 202 beside the Rhône. Paragraph 2, sentence \
                 3: the survey party recorded marker 203 beside the Rhône. \
                 Paragraph 2, sentence 4: the survey party recorded marker 204 \
                 beside the Rhône. Paragraph 2, sentence 5: the survey party \
                 recorded marker 205 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1382; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 3 of the cut-off piece asked again in pieces of half \
                 its size";
              name = "halved-half-3";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 2, sentence 3: the survey party \
                 recorded marker 203 beside the Rhône. Paragraph 2, sentence \
                 4: the survey party recorded marker 204 beside the Rhône. \
                 Paragraph 2, sentence 5: the survey party recorded marker 205 \
                 beside the Rhône. Paragraph 2, sentence 6: the survey party \
                 recorded marker 206 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party recorded marker 301 \
                 beside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 2, sentence 3: the survey party \
                 recorded marker 203 beside the Rhône. Paragraph 2, sentence \
                 4: the survey party recorded marker 204 beside the Rhône. \
                 Paragraph 2, sentence 5: the survey party recorded marker 205 \
                 beside the Rhône. Paragraph 2, sentence 6: the survey party \
                 recorded marker 206 beside the Rhône.\n\n\
                 Paragraph 3, sentence 1: the survey party recorded marker 301 \
                 beside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1382; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 4 of the cut-off piece asked again in pieces of half \
                 its size";
              name = "halved-half-4";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône. Paragraph 3, sentence 5: the survey party \
                 recorded marker 305 beside the Rhône. Paragraph 3, sentence \
                 6: the survey party recorded marker 306 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 3, sentence 2: the survey party \
                 recorded marker 302 beside the Rhône. Paragraph 3, sentence \
                 3: the survey party recorded marker 303 beside the Rhône. \
                 Paragraph 3, sentence 4: the survey party recorded marker 304 \
                 beside the Rhône. Paragraph 3, sentence 5: the survey party \
                 recorded marker 305 beside the Rhône. Paragraph 3, sentence \
                 6: the survey party recorded marker 306 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1310; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 1 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-1";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 3, sentence 4: the survey party \
                 recorded marker 304 beside the Rhône. Paragraph 3, sentence \
                 5: the survey party recorded marker 305 beside the Rhône. \
                 Paragraph 3, sentence 6: the survey party recorded marker 306 \
                 beside the Rhône.\n\n\
                 Paragraph 4, sentence 1: the survey party recorded marker 401 \
                 beside the Rhône. Paragraph 4, sentence 2: the survey party \
                 recorded marker 402 beside the Rhône. Paragraph 4, sentence \
                 3: the survey party recorded marker 403 beside the Rhône. \
                 Paragraph 4, sentence 4: the survey party recorded marker 404 \
                 beside the Rhône. Paragraph 4, sentence 5: the survey party \
                 recorded marker 405 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 3, sentence 4: the survey party \
                 recorded marker 304 beside the Rhône. Paragraph 3, sentence \
                 5: the survey party recorded marker 305 beside the Rhône. \
                 Paragraph 3, sentence 6: the survey party recorded marker 306 \
                 beside the Rhône.\n\n\
                 Paragraph 4, sentence 1: the survey party recorded marker 401 \
                 beside the Rhône. Paragraph 4, sentence 2: the survey party \
                 recorded marker 402 beside the Rhône. Paragraph 4, sentence \
                 3: the survey party recorded marker 403 beside the Rhône. \
                 Paragraph 4, sentence 4: the survey party recorded marker 404 \
                 beside the Rhône. Paragraph 4, sentence 5: the survey party \
                 recorded marker 405 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1382; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 2 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-2";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 4, sentence 3: the survey party \
                 recorded marker 403 beside the Rhône. Paragraph 4, sentence \
                 4: the survey party recorded marker 404 beside the Rhône. \
                 Paragraph 4, sentence 5: the survey party recorded marker 405 \
                 beside the Rhône. Paragraph 4, sentence 6: the survey party \
                 recorded marker 406 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party recorded marker 501 \
                 beside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 4, sentence 3: the survey party \
                 recorded marker 403 beside the Rhône. Paragraph 4, sentence \
                 4: the survey party recorded marker 404 beside the Rhône. \
                 Paragraph 4, sentence 5: the survey party recorded marker 405 \
                 beside the Rhône. Paragraph 4, sentence 6: the survey party \
                 recorded marker 406 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party recorded marker 501 \
                 beside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1382; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 3 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-3";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône. Paragraph 5, sentence 5: the survey party \
                 recorded marker 505 beside the Rhône. Paragraph 5, sentence \
                 6: the survey party recorded marker 506 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône. Paragraph 5, sentence 5: the survey party \
                 recorded marker 505 beside the Rhône. Paragraph 5, sentence \
                 6: the survey party recorded marker 506 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1310; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 4 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-4";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 5, sentence 4: the survey party \
                 recorded marker 504 beside the Rhône. Paragraph 5, sentence \
                 5: the survey party recorded marker 505 beside the Rhône. \
                 Paragraph 5, sentence 6: the survey party recorded marker 506 \
                 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party recorded marker 601 \
                 beside the Rhône. Paragraph 6, sentence 2: the survey party \
                 recorded marker 602 beside the Rhône. Paragraph 6, sentence \
                 3: the survey party recorded marker 603 beside the Rhône. \
                 Paragraph 6, sentence 4: the survey party recorded marker 604 \
                 beside the Rhône. Paragraph 6, sentence 5: the survey party \
                 recorded marker 605 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 5, sentence 4: the survey party \
                 recorded marker 504 beside the Rhône. Paragraph 5, sentence \
                 5: the survey party recorded marker 505 beside the Rhône. \
                 Paragraph 5, sentence 6: the survey party recorded marker 506 \
                 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party recorded marker 601 \
                 beside the Rhône. Paragraph 6, sentence 2: the survey party \
                 recorded marker 602 beside the Rhône. Paragraph 6, sentence \
                 3: the survey party recorded marker 603 beside the Rhône. \
                 Paragraph 6, sentence 4: the survey party recorded marker 604 \
                 beside the Rhône. Paragraph 6, sentence 5: the survey party \
                 recorded marker 605 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1382; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 5 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-5";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 6, sentence 3: the survey party \
                 recorded marker 603 beside the Rhône. Paragraph 6, sentence \
                 4: the survey party recorded marker 604 beside the Rhône. \
                 Paragraph 6, sentence 5: the survey party recorded marker 605 \
                 beside the Rhône. Paragraph 6, sentence 6: the survey party \
                 recorded marker 606 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party recorded marker 701 \
                 beside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 6, sentence 3: the survey party \
                 recorded marker 603 beside the Rhône. Paragraph 6, sentence \
                 4: the survey party recorded marker 604 beside the Rhône. \
                 Paragraph 6, sentence 5: the survey party recorded marker 605 \
                 beside the Rhône. Paragraph 6, sentence 6: the survey party \
                 recorded marker 606 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party recorded marker 701 \
                 beside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1382; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 6 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-6";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône. Paragraph 7, sentence 5: the survey party \
                 recorded marker 705 beside the Rhône. Paragraph 7, sentence \
                 6: the survey party recorded marker 706 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône. Paragraph 7, sentence 5: the survey party \
                 recorded marker 705 beside the Rhône. Paragraph 7, sentence \
                 6: the survey party recorded marker 706 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1310; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 7 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-7";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 7, sentence 4: the survey party \
                 recorded marker 704 beside the Rhône. Paragraph 7, sentence \
                 5: the survey party recorded marker 705 beside the Rhône. \
                 Paragraph 7, sentence 6: the survey party recorded marker 706 \
                 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party recorded marker 801 \
                 beside the Rhône. Paragraph 8, sentence 2: the survey party \
                 recorded marker 802 beside the Rhône. Paragraph 8, sentence \
                 3: the survey party recorded marker 803 beside the Rhône. \
                 Paragraph 8, sentence 4: the survey party recorded marker 804 \
                 beside the Rhône. Paragraph 8, sentence 5: the survey party \
                 recorded marker 805 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 7, sentence 4: the survey party \
                 recorded marker 704 beside the Rhône. Paragraph 7, sentence \
                 5: the survey party recorded marker 705 beside the Rhône. \
                 Paragraph 7, sentence 6: the survey party recorded marker 706 \
                 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party recorded marker 801 \
                 beside the Rhône. Paragraph 8, sentence 2: the survey party \
                 recorded marker 802 beside the Rhône. Paragraph 8, sentence \
                 3: the survey party recorded marker 803 beside the Rhône. \
                 Paragraph 8, sentence 4: the survey party recorded marker 804 \
                 beside the Rhône. Paragraph 8, sentence 5: the survey party \
                 recorded marker 805 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1382; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 8 of the rest of the long text, cut at the size the \
                 halves came back whole at";
              name = "halved-rest-8";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 8, sentence 3: the survey party \
                 recorded marker 803 beside the Rhône. Paragraph 8, sentence \
                 4: the survey party recorded marker 804 beside the Rhône. \
                 Paragraph 8, sentence 5: the survey party recorded marker 805 \
                 beside the Rhône. Paragraph 8, sentence 6: the survey party \
                 recorded marker 806 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 8, sentence 3: the survey party \
                 recorded marker 803 beside the Rhône. Paragraph 8, sentence \
                 4: the survey party recorded marker 804 beside the Rhône. \
                 Paragraph 8, sentence 5: the survey party recorded marker 805 \
                 beside the Rhône. Paragraph 8, sentence 6: the survey party \
                 recorded marker 806 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1467;
                      options =
                        { num_predict = 800; num_ctx = 1286; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 1 of what is left of the long text after a checkpoint, \
                 cut smaller than the attempt that died cut it";
              name = "resume-1";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 4, sentence 4: the survey party \
                 recorded marker 404 beside the Rhône. Paragraph 4, sentence \
                 5: the survey party recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party recorded marker 406 \
                 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party recorded marker 501 \
                 beside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône. Paragraph 5, sentence 5: the survey party \
                 recorded marker 505 beside the Rhône. Paragraph 5, sentence \
                 6: the survey party recorded marker 506 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 4, sentence 4: the survey party \
                 recorded marker 404 beside the Rhône. Paragraph 4, sentence \
                 5: the survey party recorded marker 405 beside the Rhône. \
                 Paragraph 4, sentence 6: the survey party recorded marker 406 \
                 beside the Rhône.\n\n\
                 Paragraph 5, sentence 1: the survey party recorded marker 501 \
                 beside the Rhône. Paragraph 5, sentence 2: the survey party \
                 recorded marker 502 beside the Rhône. Paragraph 5, sentence \
                 3: the survey party recorded marker 503 beside the Rhône. \
                 Paragraph 5, sentence 4: the survey party recorded marker 504 \
                 beside the Rhône. Paragraph 5, sentence 5: the survey party \
                 recorded marker 505 beside the Rhône. Paragraph 5, sentence \
                 6: the survey party recorded marker 506 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 2 of what is left of the long text after a checkpoint, \
                 cut smaller than the attempt that died cut it";
              name = "resume-2";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 5, sentence 4: the survey party \
                 recorded marker 504 beside the Rhône. Paragraph 5, sentence \
                 5: the survey party recorded marker 505 beside the Rhône. \
                 Paragraph 5, sentence 6: the survey party recorded marker 506 \
                 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party recorded marker 601 \
                 beside the Rhône. Paragraph 6, sentence 2: the survey party \
                 recorded marker 602 beside the Rhône. Paragraph 6, sentence \
                 3: the survey party recorded marker 603 beside the Rhône. \
                 Paragraph 6, sentence 4: the survey party recorded marker 604 \
                 beside the Rhône. Paragraph 6, sentence 5: the survey party \
                 recorded marker 605 beside the Rhône. Paragraph 6, sentence \
                 6: the survey party recorded marker 606 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 5, sentence 4: the survey party \
                 recorded marker 504 beside the Rhône. Paragraph 5, sentence \
                 5: the survey party recorded marker 505 beside the Rhône. \
                 Paragraph 5, sentence 6: the survey party recorded marker 506 \
                 beside the Rhône.\n\n\
                 Paragraph 6, sentence 1: the survey party recorded marker 601 \
                 beside the Rhône. Paragraph 6, sentence 2: the survey party \
                 recorded marker 602 beside the Rhône. Paragraph 6, sentence \
                 3: the survey party recorded marker 603 beside the Rhône. \
                 Paragraph 6, sentence 4: the survey party recorded marker 604 \
                 beside the Rhône. Paragraph 6, sentence 5: the survey party \
                 recorded marker 605 beside the Rhône. Paragraph 6, sentence \
                 6: the survey party recorded marker 606 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 3 of what is left of the long text after a checkpoint, \
                 cut smaller than the attempt that died cut it";
              name = "resume-3";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 6, sentence 4: the survey party \
                 recorded marker 604 beside the Rhône. Paragraph 6, sentence \
                 5: the survey party recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party recorded marker 606 \
                 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party recorded marker 701 \
                 beside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône. Paragraph 7, sentence 5: the survey party \
                 recorded marker 705 beside the Rhône. Paragraph 7, sentence \
                 6: the survey party recorded marker 706 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 6, sentence 4: the survey party \
                 recorded marker 604 beside the Rhône. Paragraph 6, sentence \
                 5: the survey party recorded marker 605 beside the Rhône. \
                 Paragraph 6, sentence 6: the survey party recorded marker 606 \
                 beside the Rhône.\n\n\
                 Paragraph 7, sentence 1: the survey party recorded marker 701 \
                 beside the Rhône. Paragraph 7, sentence 2: the survey party \
                 recorded marker 702 beside the Rhône. Paragraph 7, sentence \
                 3: the survey party recorded marker 703 beside the Rhône. \
                 Paragraph 7, sentence 4: the survey party recorded marker 704 \
                 beside the Rhône. Paragraph 7, sentence 5: the survey party \
                 recorded marker 705 beside the Rhône. Paragraph 7, sentence \
                 6: the survey party recorded marker 706 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "piece 4 of what is left of the long text after a checkpoint, \
                 cut smaller than the attempt that died cut it";
              name = "resume-4";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "eside the Rhône. Paragraph 7, sentence 4: the survey party \
                 recorded marker 704 beside the Rhône. Paragraph 7, sentence \
                 5: the survey party recorded marker 705 beside the Rhône. \
                 Paragraph 7, sentence 6: the survey party recorded marker 706 \
                 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party recorded marker 801 \
                 beside the Rhône. Paragraph 8, sentence 2: the survey party \
                 recorded marker 802 beside the Rhône. Paragraph 8, sentence \
                 3: the survey party recorded marker 803 beside the Rhône. \
                 Paragraph 8, sentence 4: the survey party recorded marker 804 \
                 beside the Rhône. Paragraph 8, sentence 5: the survey party \
                 recorded marker 805 beside the Rhône. Paragraph 8, sentence \
                 6: the survey party recorded marker 806 beside the Rhône.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 eside the Rhône. Paragraph 7, sentence 4: the survey party \
                 recorded marker 704 beside the Rhône. Paragraph 7, sentence \
                 5: the survey party recorded marker 705 beside the Rhône. \
                 Paragraph 7, sentence 6: the survey party recorded marker 706 \
                 beside the Rhône.\n\n\
                 Paragraph 8, sentence 1: the survey party recorded marker 801 \
                 beside the Rhône. Paragraph 8, sentence 2: the survey party \
                 recorded marker 802 beside the Rhône. Paragraph 8, sentence \
                 3: the survey party recorded marker 803 beside the Rhône. \
                 Paragraph 8, sentence 4: the survey party recorded marker 804 \
                 beside the Rhône. Paragraph 8, sentence 5: the survey party \
                 recorded marker 805 beside the Rhône. Paragraph 8, sentence \
                 6: the survey party recorded marker 806 beside the Rhône.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 1200;
                      options =
                        { num_predict = 622; num_ctx = 1200; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "the first half of the short text, asked when the answer about \
                 all of it could not be read";
              name = "unreadable-half";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5284; num_ctx = 5704; temperature = 0. };
                    };
                ];
            };
          Mark
            {
              why =
                "the first half of that half, asked when the answer about it \
                 could not be read either";
              name = "unreadable-quarter";
              params = `Assoc [ ("motivation", `String "highlighting") ];
              schema = None;
              asks = "highlighting";
              about = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method";
              prompt =
                "Identify passages in this text that merit highlighting for \
                 their importance or salience.\n\
                 Focus on content that readers should notice and remember.\n\n\
                 Guidelines:\n\
                 - Highlight key claims, findings, or conclusions\n\
                 - Highlight important definitions, terminology, or concepts\n\
                 - Highlight notable quotes or particularly striking statements\n\
                 - Highlight critical decisions, action items, or turning points\n\
                 - Select passages that are SIGNIFICANT, not just interesting\n\
                 - Avoid trivial or obvious content\n\
                 - Aim for 3-8 highlights per 2000 words (be selective)\n\n\
                 Text to analyze:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method\n\
                 ---\n\n\
                 Return a JSON array of highlights. Each highlight should have:\n\
                 - \"exact\": the exact text passage to highlight (quoted \
                 verbatim from source)\n\
                 - \"prefix\": up to 64 characters of text immediately before \
                 the passage\n\
                 - \"suffix\": up to 64 characters of text immediately after \
                 the passage\n\n\
                 Respond with a valid JSON array.\n\n\
                 Example format:\n\
                 [\n\
                \  {\"exact\": \"we will discontinue support for legacy \
                 systems by March 2025\", \"prefix\": \"After careful \
                 consideration, \", \"suffix\": \". This decision affects\"}\n\
                 ]";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 5284; num_ctx = 5687; temperature = 0. };
                    };
                ];
            };
          Yield
            {
              why =
                "a yield job for a Markdown resource of prose in the English \
                 of the United States, focused on a resource, citing its \
                 sources, with a temperature and a length";
              name = "yield-markdown";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "The Analytical Engine");
                    ( "storageUri",
                      `String "file://generated/analytical-engine.md" );
                    ("prompt", `String "Write three sentences.");
                    ("entityTypes", `List [ `String "Person" ]);
                    ("language", `String "en-US");
                    ("sourceLanguage", `String "en");
                    ("temperature", `Float 0.2);
                    ("maxTokens", `Int 300);
                    ("structure", `String "prose");
                    ("cite", `Bool true);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ("name", `String "Notes on the engine");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Ada Lovelace published the first \
                                           program in 1843 — a method for \
                                           computing Bernoulli numbers on the \
                                           Analytical Engine.\n\n\
                                           Charles Babbage designed the engine \
                                           in London, but it was never built. \
                                           Lovelace argued that the engine \
                                           could manipulate symbols as well as \
                                           numbers; nobody tested that claim \
                                           for a century.\n\n\
                                           The program was naïve by later \
                                           standards, and London ignored it. \
                                           London was wrong.\n" );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n";
              prompt =
                "Generate a concise, informative resource about \"The \
                 Analytical Engine\".\n\
                 Instruction: Write three sentences.\n\
                 Focus on these entity types: Person.\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\n\
                 ---\n\n\
                 The source resource and embedded context are in English.\n\n\
                 Requirements:\n\
                 - Aim for approximately 300 tokens of content\n\
                 - Be factual and informative\n\
                 - Write flowing, well-structured paragraphs with no section \
                 headings\n\
                 - Ground every claim in the provided context. Cite each claim \
                 by wrapping its words, where they stand in your sentence, as \
                 [[<id>: the claim's words]], where <id> is an id shown in \
                 square brackets in the context above (for a passage labeled \
                 [abc], write [[abc: the words that passage supports]]). A \
                 claim drawn from several passages lists their ids, separated \
                 by commas: [[abc,def: the claim's words]]. Wrap only the \
                 words a source supports, cite each source once per claim, and \
                 cite only ids that appear in the context. Prefer wrapping \
                 words: a bare [[<id>]] is replaced by that source's name, so \
                 write one only where the source's name belongs in your \
                 sentence.\n\
                 - Use markdown formatting\n\
                 - Write the response as markdown";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 300; num_ctx = 837; temperature = 0.2 };
                    };
                  Ollama
                    {
                      context_length = 694;
                      options =
                        { num_predict = 300; num_ctx = 694; temperature = 0.2 };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 300;
                      stream = false;
                    };
                  Anthropic
                    {
                      max_input_tokens = 400;
                      max_output_tokens = 300;
                      max_tokens = 300;
                      stream = false;
                    };
                ];
            };
          Yield
            {
              why =
                "a yield job whose length an Anthropic engine asks for as one \
                 message";
              name = "yield-21333";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "The Analytical Engine");
                    ( "storageUri",
                      `String "file://generated/anthropic-yield-whole.md" );
                    ("prompt", `String "Write three sentences.");
                    ("entityTypes", `List [ `String "Person" ]);
                    ("language", `String "en");
                    ("sourceLanguage", `String "en");
                    ("structure", `String "prose");
                    ("cite", `Bool true);
                    ("maxTokens", `Int 21333);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ("name", `String "Notes on the engine");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Ada Lovelace published the first \
                                           program in 1843 — a method for \
                                           computing Bernoulli numbers on the \
                                           Analytical Engine.\n\n\
                                           Charles Babbage designed the engine \
                                           in London, but it was never built. \
                                           Lovelace argued that the engine \
                                           could manipulate symbols as well as \
                                           numbers; nobody tested that claim \
                                           for a century.\n\n\
                                           The program was naïve by later \
                                           standards, and London ignored it. \
                                           London was wrong.\n" );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n";
              prompt =
                "Generate a concise, informative resource about \"The \
                 Analytical Engine\".\n\
                 Instruction: Write three sentences.\n\
                 Focus on these entity types: Person.\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\n\
                 ---\n\n\
                 The source resource and embedded context are in English.\n\n\
                 Requirements:\n\
                 - Aim for approximately 21333 tokens of content\n\
                 - Be factual and informative\n\
                 - Write flowing, well-structured paragraphs with no section \
                 headings\n\
                 - Ground every claim in the provided context. Cite each claim \
                 by wrapping its words, where they stand in your sentence, as \
                 [[<id>: the claim's words]], where <id> is an id shown in \
                 square brackets in the context above (for a passage labeled \
                 [abc], write [[abc: the words that passage supports]]). A \
                 claim drawn from several passages lists their ids, separated \
                 by commas: [[abc,def: the claim's words]]. Wrap only the \
                 words a source supports, cite each source once per claim, and \
                 cite only ids that appear in the context. Prefer wrapping \
                 words: a bare [[<id>]] is replaced by that source's name, so \
                 write one only where the source's name belongs in your \
                 sentence.\n\
                 - Use markdown formatting\n\
                 - Write the response as markdown";
              requests =
                [
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 21333;
                      stream = false;
                    };
                ];
            };
          Yield
            {
              why =
                "a yield job long enough that an Anthropic engine asks for it \
                 as a stream";
              name = "yield-21334";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "The Analytical Engine");
                    ( "storageUri",
                      `String "file://generated/anthropic-yield-streamed.md" );
                    ("prompt", `String "Write three sentences.");
                    ("entityTypes", `List [ `String "Person" ]);
                    ("language", `String "en");
                    ("sourceLanguage", `String "en");
                    ("structure", `String "prose");
                    ("cite", `Bool true);
                    ("maxTokens", `Int 21334);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ("name", `String "Notes on the engine");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Ada Lovelace published the first \
                                           program in 1843 — a method for \
                                           computing Bernoulli numbers on the \
                                           Analytical Engine.\n\n\
                                           Charles Babbage designed the engine \
                                           in London, but it was never built. \
                                           Lovelace argued that the engine \
                                           could manipulate symbols as well as \
                                           numbers; nobody tested that claim \
                                           for a century.\n\n\
                                           The program was naïve by later \
                                           standards, and London ignored it. \
                                           London was wrong.\n" );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n";
              prompt =
                "Generate a concise, informative resource about \"The \
                 Analytical Engine\".\n\
                 Instruction: Write three sentences.\n\
                 Focus on these entity types: Person.\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\n\
                 ---\n\n\
                 The source resource and embedded context are in English.\n\n\
                 Requirements:\n\
                 - Aim for approximately 21334 tokens of content\n\
                 - Be factual and informative\n\
                 - Write flowing, well-structured paragraphs with no section \
                 headings\n\
                 - Ground every claim in the provided context. Cite each claim \
                 by wrapping its words, where they stand in your sentence, as \
                 [[<id>: the claim's words]], where <id> is an id shown in \
                 square brackets in the context above (for a passage labeled \
                 [abc], write [[abc: the words that passage supports]]). A \
                 claim drawn from several passages lists their ids, separated \
                 by commas: [[abc,def: the claim's words]]. Wrap only the \
                 words a source supports, cite each source once per claim, and \
                 cite only ids that appear in the context. Prefer wrapping \
                 words: a bare [[<id>]] is replaced by that source's name, so \
                 write one only where the source's name belongs in your \
                 sentence.\n\
                 - Use markdown formatting\n\
                 - Write the response as markdown";
              requests =
                [
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 21334;
                      stream = true;
                    };
                ];
            };
          Yield
            {
              why =
                "a yield job of plain text in the German of Switzerland, \
                 focused on an annotation with a hint from its author";
              name = "yield-annotation";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "Charles Babbage");
                    ("storageUri", `String "file://generated/babbage.txt");
                    ("language", `String "de-CH");
                    ("outputMediaType", `String "text/plain");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ws-focus");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [
                                            ( "source",
                                              `String "res-ws-yield-source" );
                                            ( "selector",
                                              `List
                                                [
                                                  `Assoc
                                                    [
                                                      ( "type",
                                                        `String
                                                          "TextPositionSelector"
                                                      );
                                                      ("start", `Int 119);
                                                      ("end", `Int 134);
                                                    ];
                                                  `Assoc
                                                    [
                                                      ( "type",
                                                        `String
                                                          "TextQuoteSelector" );
                                                      ( "exact",
                                                        `String
                                                          "Charles Babbage" );
                                                    ];
                                                ] );
                                          ] );
                                      ( "body",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ("type", `String "TextualBody");
                                                ("value", `String "Person");
                                                ("purpose", `String "tagging");
                                              ];
                                          ] );
                                      ( "created",
                                        `String "2026-01-01T00:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ("name", `String "Notes on the engine");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "selected",
                                  `Assoc
                                    [
                                      ( "before",
                                        `String "on the Analytical Engine.\n\n"
                                      );
                                      ("text", `String "Charles Babbage");
                                      ( "after",
                                        `String " designed the engine in London"
                                      );
                                    ] );
                                ( "userHint",
                                  `String "the mathematician, not the banker" );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "...on the Analytical Engine.\n\n\n\
                 **[Charles Babbage]**\n\
                \ designed the engine in London...";
              prompt =
                "Generate a concise, informative resource about \"Charles \
                 Babbage\".\n\n\n\n\
                 Annotation context:\n\
                 - Annotation motivation: linking\n\
                 - Source resource: Notes on the engine [res-ws-yield-source]\n\
                 - User hint (steers what to generate): the mathematician, not \
                 the banker\n\n\
                 Source document context:\n\
                 ---\n\
                 ...on the Analytical Engine.\n\n\n\
                 **[Charles Babbage]**\n\
                \ designed the engine in London...\n\
                 ---\n\n\n\
                 IMPORTANT: Write the entire resource in German (de-CH).\n\n\
                 Requirements:\n\
                 - Aim for approximately 500 tokens of content\n\
                 - Be factual and informative\n\
                 - Write the response as plain text — no formatting markup (no \
                 #, *, backticks, headings, or links)\n\
                 - Begin with the title on its own first line";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 500; num_ctx = 765; temperature = 0.7 };
                    };
                ];
            };
          Yield
            {
              why =
                "a yield job for a PDF in sections, which the model writes as \
                 Typst, focused on a resource whose name has punctuation, \
                 citing its sources";
              name = "yield-pdf";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "The Analytical Engine");
                    ( "storageUri",
                      `String "file://generated/analytical-engine.pdf" );
                    ("prompt", `String "Write one section.");
                    ("language", `String "en");
                    ("temperature", `Float 0.2);
                    ("maxTokens", `Int 300);
                    ("structure", `String "sections");
                    ("cite", `Bool true);
                    ("outputMediaType", `String "application/pdf");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ( "name",
                                        `String "Notes on the engine (1843)" );
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Ada Lovelace published the first \
                                           program in 1843 — a method for \
                                           computing Bernoulli numbers on the \
                                           Analytical Engine.\n\n\
                                           Charles Babbage designed the engine \
                                           in London, but it was never built. \
                                           Lovelace argued that the engine \
                                           could manipulate symbols as well as \
                                           numbers; nobody tested that claim \
                                           for a century.\n\n\
                                           The program was naïve by later \
                                           standards, and London ignored it. \
                                           London was wrong.\n" );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n";
              prompt =
                "Generate a concise, informative resource about \"The \
                 Analytical Engine\".\n\
                 Instruction: Write one section.\n\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine (1843) [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\n\
                 ---\n\n\
                 Requirements:\n\
                 - Aim for approximately 300 tokens of content\n\
                 - Be factual and informative\n\
                 - Organize the content into titled sections (= Heading) with \
                 well-structured paragraphs\n\
                 - Ground every claim in the provided context. Cite each claim \
                 by wrapping its words, where they stand in your sentence, as \
                 [[<id>: the claim's words]], where <id> is an id shown in \
                 square brackets in the context above (for a passage labeled \
                 [abc], write [[abc: the words that passage supports]]). A \
                 claim drawn from several passages lists their ids, separated \
                 by commas: [[abc,def: the claim's words]]. Wrap only the \
                 words a source supports, cite each source once per claim, and \
                 cite only ids that appear in the context. Prefer wrapping \
                 words: a bare [[<id>]] is replaced by that source's name, so \
                 write one only where the source's name belongs in your \
                 sentence.\n\
                 - Write the response as Typst markup (the Typst typesetting \
                 language — not markdown, not LaTeX)\n\
                 - Headings are written as = Heading (deeper levels == \
                 Subheading); everything else is plain prose paragraphs\n\
                 - Do not emit markdown syntax or code fences";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 300; num_ctx = 873; temperature = 0.2 };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 300;
                      stream = false;
                    };
                ];
            };
          Yield
            {
              why =
                "the same job, asked again with the source the compiler \
                 refused and what the compiler said of it";
              name = "yield-pdf-repair";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "The Analytical Engine");
                    ( "storageUri",
                      `String "file://generated/analytical-engine.pdf" );
                    ("prompt", `String "Write one section.");
                    ("language", `String "en");
                    ("temperature", `Float 0.2);
                    ("maxTokens", `Int 300);
                    ("structure", `String "sections");
                    ("cite", `Bool true);
                    ("outputMediaType", `String "application/pdf");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ( "name",
                                        `String "Notes on the engine (1843)" );
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Ada Lovelace published the first \
                                           program in 1843 — a method for \
                                           computing Bernoulli numbers on the \
                                           Analytical Engine.\n\n\
                                           Charles Babbage designed the engine \
                                           in London, but it was never built. \
                                           Lovelace argued that the engine \
                                           could manipulate symbols as well as \
                                           numbers; nobody tested that claim \
                                           for a century.\n\n\
                                           The program was naïve by later \
                                           standards, and London ignored it. \
                                           London was wrong.\n" );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair =
                Some
                  {
                    error =
                      "error: unclosed delimiter\n\
                      \  ┌─ doc.typ:3:14\n\
                      \  │\n\
                       3 │ It was never [built.\n\
                      \  │              ^\n";
                    source = "= The Analytical Engine\n\nIt was never [built.";
                  };
              piece =
                "Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n";
              prompt =
                "Generate a concise, informative resource about \"The \
                 Analytical Engine\".\n\
                 Instruction: Write one section.\n\n\
                 Your previous attempt failed to compile. Fix the error and \
                 return the complete corrected document — full source, not a \
                 diff.\n\
                 Compile error:\n\
                 error: unclosed delimiter\n\
                \  ┌─ doc.typ:3:14\n\
                \  │\n\
                 3 │ It was never [built.\n\
                \  │              ^\n\n\
                 Previous source:\n\
                 = The Analytical Engine\n\n\
                 It was never [built.\n\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine (1843) [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Ada Lovelace published the first program in 1843 — a method \
                 for computing Bernoulli numbers on the Analytical Engine.\n\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built. Lovelace argued that the engine could manipulate \
                 symbols as well as numbers; nobody tested that claim for a \
                 century.\n\n\
                 The program was naïve by later standards, and London ignored \
                 it. London was wrong.\n\n\
                 ---\n\n\
                 Requirements:\n\
                 - Aim for approximately 300 tokens of content\n\
                 - Be factual and informative\n\
                 - Organize the content into titled sections (= Heading) with \
                 well-structured paragraphs\n\
                 - Ground every claim in the provided context. Cite each claim \
                 by wrapping its words, where they stand in your sentence, as \
                 [[<id>: the claim's words]], where <id> is an id shown in \
                 square brackets in the context above (for a passage labeled \
                 [abc], write [[abc: the words that passage supports]]). A \
                 claim drawn from several passages lists their ids, separated \
                 by commas: [[abc,def: the claim's words]]. Wrap only the \
                 words a source supports, cite each source once per claim, and \
                 cite only ids that appear in the context. Prefer wrapping \
                 words: a bare [[<id>]] is replaced by that source's name, so \
                 write one only where the source's name belongs in your \
                 sentence.\n\
                 - Write the response as Typst markup (the Typst typesetting \
                 language — not markdown, not LaTeX)\n\
                 - Headings are written as = Heading (deeper levels == \
                 Subheading); everything else is plain prose paragraphs\n\
                 - Do not emit markdown syntax or code fences";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 300; num_ctx = 962; temperature = 0.2 };
                    };
                  Anthropic
                    {
                      max_input_tokens = 200000;
                      max_output_tokens = 64000;
                      max_tokens = 300;
                      stream = false;
                    };
                ];
            };
          Yield
            {
              why =
                "a yield job that states the task a job with none is given, \
                 organized as prose";
              name = "yield-resource";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "The engine");
                    ("storageUri", `String "file://generated/engine.md");
                    ("task", `String "resource");
                    ("structure", `String "prose");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ("name", `String "Notes on the engine");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Charles Babbage designed the engine \
                                           in London, but it was never built.\n"
                                      );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "Charles Babbage designed the engine in London, but it was \
                 never built.\n";
              prompt =
                "Generate a concise, informative resource about \"The \
                 engine\".\n\n\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built.\n\n\
                 ---\n\n\
                 Requirements:\n\
                 - Aim for approximately 500 tokens of content\n\
                 - Be factual and informative\n\
                 - Write flowing, well-structured paragraphs with no section \
                 headings\n\
                 - Use markdown formatting\n\
                 - Write the response as markdown";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 500; num_ctx = 700; temperature = 0.7 };
                    };
                ];
            };
          Yield
            {
              why = "a yield job that asks for an answer, organized in sections";
              name = "yield-answer";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "Who designed the engine?");
                    ("storageUri", `String "file://generated/engine-answer.md");
                    ("task", `String "answer");
                    ("structure", `String "sections");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ("name", `String "Notes on the engine");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Charles Babbage designed the engine \
                                           in London, but it was never built.\n"
                                      );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "Charles Babbage designed the engine in London, but it was \
                 never built.\n";
              prompt =
                "Answer the following question directly and concisely, \
                 grounded in the provided context: \"Who designed the \
                 engine?\"\n\n\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built.\n\n\
                 ---\n\n\
                 Requirements:\n\
                 - Aim for approximately 500 tokens of content\n\
                 - Be factual and informative\n\
                 - Organize the content into titled sections (## Section) with \
                 well-structured paragraphs\n\
                 - Start with a clear heading (# Title)\n\
                 - Use markdown formatting\n\
                 - Write the response as markdown";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 500; num_ctx = 735; temperature = 0.7 };
                    };
                ];
            };
          Yield
            {
              why = "a yield job that asks for a summary, organized as a chat";
              name = "yield-summary";
              params =
                `Assoc
                  [
                    ("yields", `String "resource");
                    ("title", `String "Notes on the engine");
                    ("storageUri", `String "file://generated/engine-summary.md");
                    ("task", `String "summary");
                    ("structure", `String "chat");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org");
                                      ("@id", `String "res-ws-yield-source");
                                      ("name", `String "Notes on the engine");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                A_file.checksum 'd';
                                                ( "storageUri",
                                                  `String
                                                    "file://worker-service/res-ws-yield-source"
                                                );
                                                ("rel", `String "display");
                                              ];
                                          ] );
                                    ] );
                                ( "content",
                                  `Assoc
                                    [
                                      ( "main",
                                        `String
                                          "Charles Babbage designed the engine \
                                           in London, but it was never built.\n"
                                      );
                                      ("related", `Assoc []);
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc [ ("nodes", `List []); ("edges", `List []) ]
                          );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              repair = None;
              piece =
                "Charles Babbage designed the engine in London, but it was \
                 never built.\n";
              prompt =
                "Write a concise summary of \"Notes on the engine\".\n\n\n\n\
                 Resource context:\n\
                 - Resource: Notes on the engine [res-ws-yield-source]\n\n\
                 Resource content:\n\
                 ---\n\
                 Charles Babbage designed the engine in London, but it was \
                 never built.\n\n\
                 ---\n\n\
                 Requirements:\n\
                 - Aim for approximately 500 tokens of content\n\
                 - Be factual and informative\n\
                 - Structure the content as a conversational chat transcript — \
                 a sequence of alternating, speaker-labeled turns (no section \
                 headings)\n\
                 - Use markdown formatting\n\
                 - Write the response as markdown";
              requests =
                [
                  Ollama
                    {
                      context_length = 8192;
                      options =
                        { num_predict = 500; num_ctx = 717; temperature = 0.7 };
                    };
                ];
            };
        ];
    }
