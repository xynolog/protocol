open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_prompt_cases

let v =
  Author.table "librarian" "prompt-cases" ~stamp
    {
      comment =
        "The five prompts the Librarian sends a model, as every implementation \
         of the Librarian must write them: what each is made from, and its \
         text to the last character. Every Librarian runs every case and fails \
         on a difference, in whatever language it is written. WHAT A CASE \
         STATES. `prompt` says which of the five it is. `from` is what it is \
         made from. `text` is the prompt. `maxTokens` is the token limit it is \
         sent with, and `temperature` the temperature. TWO OF THE FIVE ARE \
         ASKED FOR ELEMENTS, `score` and `reference-suggestions`: each is sent \
         as a request for an array whose every element the provider holds to a \
         JSON Schema, and `elements` names that schema for each prompt, by the \
         prompt's name, by the schema's `$id`: score's is \
         librarian/elements/LibrarianPromptScore.json and \
         reference-suggestions' is \
         librarian/elements/LibrarianPromptSuggestion.json. What is sent for \
         each is librarian/answer-formats.json's row of its name. What is read \
         from the elements is specs/src/librarian/reply-cases.json's. The \
         other three are asked for text. A TEXT IN PIECES. A text, in `from` \
         or as `text`, is a string. Where it is long enough to be hard to \
         count it is a list of pieces instead: each piece is a string or `{ \
         \"repeat\": s, \"times\": n }`, which is s written n times, and the \
         text is the pieces one after another. THE TEXT IS EXACT. Lines are \
         parted by a line feed, and a prompt ends with no line feed. A line \
         that is optional and absent leaves nothing behind, with one \
         exception, in `resource-summary`. One prompt can end in a space, \
         `annotation-summary`. A case shows each. A list of names or of entity \
         types is written with a comma and a space between its items. `score` \
         asks how well each candidate answers a reference. Of `from`: \
         `selected` is the text the annotation selects and `hint` is what its \
         author typed to say what is meant; a case states one or both. The \
         passage is the two with a space, an em dash (U+2014) and a space \
         between them, and the search term is the two with one space between \
         them; where there is one of them, it is both. `motivation` is the \
         annotation's, and `source` the name of the resource it is on. `body` \
         is the text of the annotation's body, where it has one: it is a line \
         only for an annotation that comments (`Comment`) or assesses \
         (`Assessment`). `entityTypes` are the annotation's. `connected` are \
         the names of the resources its resource is connected to, in the order \
         the gathered graph has them: the first five are named. `relationship` \
         is the relationship sentence gathered for it. `candidates` are the \
         candidates, each with its id, its name and its entity types; one with \
         no entity types is listed with `none`. Twenty candidates at most are \
         listed. Which candidates are listed, and in what order, where one is \
         a better match than another before the model is asked, is not this \
         table's: every case's candidates are in an order no such rule \
         changes. `relationship` asks for the sentence that says how a passage \
         relates to what is around it. Of `from`: `passage` is the text the \
         annotation selects. `connected` are the names of the resources its \
         resource is connected to: the first ten are named. `citedBy` are the \
         names of the resources that cite its resource, each once: the first \
         five are named. `siblingEntityTypes` are the entity types of the \
         other annotations on its resource, each once: the first ten are \
         named. `entityTypes` are the annotation's own, and all are named. \
         `resource-summary` asks for a summary of a resource. Of `from`: \
         `name` is the resource's name, `content` its text, `entityTypes` its \
         entity types. With no entity types their line is empty and is still \
         there, so two empty lines follow the first line. A content longer \
         than 2,000 is cut to its first 2,000, and three full stops follow it. \
         `reference-suggestions` asks what to look at next for a reference. Of \
         `from`: `title` is its title, `entityType` one entity type, `stub` a \
         short text already written for it. An `entityType` or a `stub` that \
         is the empty string is absent. A stub longer than 500 is cut to its \
         first 500, and nothing follows it. `annotation-summary` asks for a \
         summary of a passage where it stands. Of `from`: `resource` is the \
         name of the resource, and `before`, `selected` and `after` are its \
         text before the passage, the passage, and its text after. The prompt \
         has the last 200 of what is before and the first 200 of what is \
         after. `entityTypes` are the annotation's: with none, the last line \
         ends with the space after its colon. WHAT A CUT COUNTS is not held \
         here: every text near a cut is of characters of the basic plane, \
         where every count is the same. Add a case here before changing an \
         implementation.";
      elements =
        {
          score =
            Author.schema
              ~ref_:(Author.ref Definitions_schemas.Librarian_prompt_score.v)
              ();
          reference_suggestions =
            Author.schema
              ~ref_:
                (Author.ref Definitions_schemas.Librarian_prompt_suggestion.v)
              ();
        };
      cases =
        [
          Score
            {
              why =
                "the least a score prompt holds: the passage, the search term, \
                 the annotation's motivation, the name of its resource, and \
                 the candidates; a candidate with no entity types is listed \
                 with `none`";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "each candidate is a numbered line with its name, its id and \
                 its entity types";
              prompt = "score";
              from =
                {
                  selected = Some "the thunderer";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-zeus";
                        name = "Zeus";
                        entity_types = [ "Person"; "Deity" ];
                      };
                      {
                        id = "res-olympus";
                        name = "Mount Olympus";
                        entity_types = [ "Place" ];
                      };
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"the thunderer\"\n\
                   Search term: \"the thunderer\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\n\
                   Candidates:\n\
                   1. \"Zeus\" (id: res-zeus, types: Person, Deity)\n\
                   2. \"Mount Olympus\" (id: res-olympus, types: Place)\n\
                   3. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "with a hint and no selected text, the hint is the passage and \
                 the search term";
              prompt = "score";
              from =
                {
                  selected = None;
                  hint = Some "king of the gods";
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"king of the gods\"\n\
                   Search term: \"king of the gods\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "with selected text and a hint, the passage has an em dash \
                 between them and the search term a space";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = Some "king of the gods";
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus — king of the gods\"\n\
                   Search term: \"Zeus king of the gods\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why = "a comment's text is a line, after the name of the resource";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Commenting;
                  source = "Greek Myths";
                  body = Some "Is this the Zeus of Hesiod?";
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: commenting\n\
                   Source resource: Greek Myths\n\
                   Comment: Is this the Zeus of Hesiod?\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why = "an assessment's text is a line too, under its own label";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Assessing;
                  source = "Greek Myths";
                  body = Some "The dating given here is doubtful.";
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: assessing\n\
                   Source resource: Greek Myths\n\
                   Assessment: The dating given here is doubtful.\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why = "a comment with no body has no comment line";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Commenting;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: commenting\n\
                   Source resource: Greek Myths\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "the text of a body is a line only for a comment or an \
                 assessment: a reference whose body has text has none";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = Some "Deity";
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why = "the annotation's entity types are a line";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [ "Person"; "Deity" ];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\
                   Annotation entity types: Person, Deity\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "the resources its resource is connected to are a line of \
                 their names";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [ "Mount Olympus"; "Hera" ];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\
                   Connected resources: Mount Olympus, Hera\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why = "of six connected resources the first five are named";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected =
                    [
                      "Hera"; "Poseidon"; "Hades"; "Demeter"; "Hestia"; "Athena";
                    ];
                  relationship = None;
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\
                   Connected resources: Hera, Poseidon, Hades, Demeter, Hestia\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "the relationship sentence gathered for the annotation is a \
                 line";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [];
                  relationship =
                    Some
                      "The passage names a god. A resource about that god \
                       would resolve it.";
                  candidates =
                    [
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\
                   Relationship context: The passage names a god. A resource \
                   about that god would resolve it.\n\n\
                   Candidates:\n\
                   1. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "with every line present they come in this order: motivation, \
                 resource, comment, entity types, connected resources, \
                 relationship";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = Some "king of the gods";
                  motivation = Commenting;
                  source = "Greek Myths";
                  body = Some "Which Zeus is meant?";
                  entity_types = [ "Deity" ];
                  connected = [ "Hera"; "Mount Olympus" ];
                  relationship =
                    Some
                      "The passage names a god. A resource about that god \
                       would resolve it.";
                  candidates =
                    [
                      {
                        id = "res-zeus";
                        name = "Zeus";
                        entity_types = [ "Deity"; "Person" ];
                      };
                      {
                        id = "res-crete";
                        name = "Crete";
                        entity_types = [ "Place" ];
                      };
                      {
                        id = "res-theogony";
                        name = "Theogony";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus — king of the gods\"\n\
                   Search term: \"Zeus king of the gods\"\n\
                   Annotation motivation: commenting\n\
                   Source resource: Greek Myths\n\
                   Comment: Which Zeus is meant?\n\
                   Annotation entity types: Deity\n\
                   Connected resources: Hera, Mount Olympus\n\
                   Relationship context: The passage names a god. A resource \
                   about that god would resolve it.\n\n\
                   Candidates:\n\
                   1. \"Zeus\" (id: res-zeus, types: Deity, Person)\n\
                   2. \"Crete\" (id: res-crete, types: Place)\n\
                   3. \"Theogony\" (id: res-theogony, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Score
            {
              why =
                "twenty candidates at most are listed: of these twenty-one, \
                 none a better match than another, the last is left out";
              prompt = "score";
              from =
                {
                  selected = Some "Zeus";
                  hint = None;
                  motivation = Linking;
                  source = "Greek Myths";
                  body = None;
                  entity_types = [];
                  connected = [];
                  relationship = None;
                  candidates =
                    [
                      { id = "cand-1"; name = "Candidate 1"; entity_types = [] };
                      { id = "cand-2"; name = "Candidate 2"; entity_types = [] };
                      { id = "cand-3"; name = "Candidate 3"; entity_types = [] };
                      { id = "cand-4"; name = "Candidate 4"; entity_types = [] };
                      { id = "cand-5"; name = "Candidate 5"; entity_types = [] };
                      { id = "cand-6"; name = "Candidate 6"; entity_types = [] };
                      { id = "cand-7"; name = "Candidate 7"; entity_types = [] };
                      { id = "cand-8"; name = "Candidate 8"; entity_types = [] };
                      { id = "cand-9"; name = "Candidate 9"; entity_types = [] };
                      {
                        id = "cand-10";
                        name = "Candidate 10";
                        entity_types = [];
                      };
                      {
                        id = "cand-11";
                        name = "Candidate 11";
                        entity_types = [];
                      };
                      {
                        id = "cand-12";
                        name = "Candidate 12";
                        entity_types = [];
                      };
                      {
                        id = "cand-13";
                        name = "Candidate 13";
                        entity_types = [];
                      };
                      {
                        id = "cand-14";
                        name = "Candidate 14";
                        entity_types = [];
                      };
                      {
                        id = "cand-15";
                        name = "Candidate 15";
                        entity_types = [];
                      };
                      {
                        id = "cand-16";
                        name = "Candidate 16";
                        entity_types = [];
                      };
                      {
                        id = "cand-17";
                        name = "Candidate 17";
                        entity_types = [];
                      };
                      {
                        id = "cand-18";
                        name = "Candidate 18";
                        entity_types = [];
                      };
                      {
                        id = "cand-19";
                        name = "Candidate 19";
                        entity_types = [];
                      };
                      {
                        id = "cand-20";
                        name = "Candidate 20";
                        entity_types = [];
                      };
                      {
                        id = "cand-21";
                        name = "Candidate 21";
                        entity_types = [];
                      };
                    ];
                };
              text =
                String
                  "Given this passage and context, score each candidate \
                   resource's semantic relevance on a scale of 0.0 to 1.0.\n\n\
                   Passage: \"Zeus\"\n\
                   Search term: \"Zeus\"\n\
                   Annotation motivation: linking\n\
                   Source resource: Greek Myths\n\n\
                   Candidates:\n\
                   1. \"Candidate 1\" (id: cand-1, types: none)\n\
                   2. \"Candidate 2\" (id: cand-2, types: none)\n\
                   3. \"Candidate 3\" (id: cand-3, types: none)\n\
                   4. \"Candidate 4\" (id: cand-4, types: none)\n\
                   5. \"Candidate 5\" (id: cand-5, types: none)\n\
                   6. \"Candidate 6\" (id: cand-6, types: none)\n\
                   7. \"Candidate 7\" (id: cand-7, types: none)\n\
                   8. \"Candidate 8\" (id: cand-8, types: none)\n\
                   9. \"Candidate 9\" (id: cand-9, types: none)\n\
                   10. \"Candidate 10\" (id: cand-10, types: none)\n\
                   11. \"Candidate 11\" (id: cand-11, types: none)\n\
                   12. \"Candidate 12\" (id: cand-12, types: none)\n\
                   13. \"Candidate 13\" (id: cand-13, types: none)\n\
                   14. \"Candidate 14\" (id: cand-14, types: none)\n\
                   15. \"Candidate 15\" (id: cand-15, types: none)\n\
                   16. \"Candidate 16\" (id: cand-16, types: none)\n\
                   17. \"Candidate 17\" (id: cand-17, types: none)\n\
                   18. \"Candidate 18\" (id: cand-18, types: none)\n\
                   19. \"Candidate 19\" (id: cand-19, types: none)\n\
                   20. \"Candidate 20\" (id: cand-20, types: none)\n\n\
                   Answer with one element for each candidate: its number as \
                   `candidate` and its score as `score`.";
              max_tokens = 400;
              temperature = 0.1;
            };
          Relationship
            {
              why =
                "the least a relationship prompt holds: the passage, between \
                 the request and the word `Summary:`";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [];
                  cited_by = [];
                  sibling_entity_types = [];
                  entity_types = [];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why =
                "the resources its resource is connected to are a line of \
                 their names";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [ "Black Hawk"; "Treaty of St. Louis" ];
                  cited_by = [];
                  sibling_entity_types = [];
                  entity_types = [];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Connected resources: Black Hawk, Treaty of St. Louis\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why =
                "the resources that cite its resource are a line of their names";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [];
                  cited_by = [ "Sauk History"; "Illinois Territory" ];
                  sibling_entity_types = [];
                  entity_types = [];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Cited by: Sauk History, Illinois Territory\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why =
                "the entity types of the other annotations on its resource are \
                 a line";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [];
                  cited_by = [];
                  sibling_entity_types = [ "Person"; "Place" ];
                  entity_types = [];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Sibling entity types: Person, Place\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why =
                "the annotation's own entity types are a line, and are not \
                 among its siblings'";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [];
                  cited_by = [];
                  sibling_entity_types = [];
                  entity_types = [ "Event"; "Treaty" ];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Annotation entity types: Event, Treaty\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why =
                "with every line present they come in this order: passage, \
                 connected resources, cited by, sibling entity types, \
                 annotation entity types";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [ "Black Hawk"; "Treaty of St. Louis" ];
                  cited_by = [ "Sauk History"; "Illinois Territory" ];
                  sibling_entity_types = [ "Person"; "Place" ];
                  entity_types = [ "Event"; "Treaty" ];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Connected resources: Black Hawk, Treaty of St. Louis\n\
                   Cited by: Sauk History, Illinois Territory\n\
                   Sibling entity types: Person, Place\n\
                   Annotation entity types: Event, Treaty\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why = "of eleven connected resources the first ten are named";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected =
                    [
                      "Peer 1";
                      "Peer 2";
                      "Peer 3";
                      "Peer 4";
                      "Peer 5";
                      "Peer 6";
                      "Peer 7";
                      "Peer 8";
                      "Peer 9";
                      "Peer 10";
                      "Peer 11";
                    ];
                  cited_by = [];
                  sibling_entity_types = [];
                  entity_types = [];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Connected resources: Peer 1, Peer 2, Peer 3, Peer 4, Peer \
                   5, Peer 6, Peer 7, Peer 8, Peer 9, Peer 10\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why = "of six resources that cite it the first five are named";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [];
                  cited_by =
                    [
                      "Citer 1";
                      "Citer 2";
                      "Citer 3";
                      "Citer 4";
                      "Citer 5";
                      "Citer 6";
                    ];
                  sibling_entity_types = [];
                  entity_types = [];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Cited by: Citer 1, Citer 2, Citer 3, Citer 4, Citer 5\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why = "of eleven sibling entity types the first ten are named";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [];
                  cited_by = [];
                  sibling_entity_types =
                    [
                      "Person";
                      "Place";
                      "Event";
                      "Treaty";
                      "Tribe";
                      "River";
                      "Fort";
                      "Law";
                      "Date";
                      "Army";
                      "Town";
                    ];
                  entity_types = [];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Sibling entity types: Person, Place, Event, Treaty, Tribe, \
                   River, Fort, Law, Date, Army\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Relationship
            {
              why =
                "the annotation's own entity types are all named, eleven of \
                 them here";
              prompt = "relationship";
              from =
                {
                  passage = "the treaty of 1804";
                  connected = [];
                  cited_by = [];
                  sibling_entity_types = [];
                  entity_types =
                    [
                      "Person";
                      "Place";
                      "Event";
                      "Treaty";
                      "Tribe";
                      "River";
                      "Fort";
                      "Law";
                      "Date";
                      "Army";
                      "Town";
                    ];
                };
              text =
                String
                  "Given this annotation passage and its knowledge graph \
                   neighborhood, write a 1-2 sentence summary of how this \
                   passage relates to its surrounding resources and what kind \
                   of resource would best resolve this reference.\n\n\
                   Passage: \"the treaty of 1804\"\n\
                   Annotation entity types: Person, Place, Event, Treaty, \
                   Tribe, River, Fort, Law, Date, Army, Town\n\n\
                   Summary:";
              max_tokens = 150;
              temperature = 0.3;
            };
          Resource_summary
            {
              why =
                "a resource's summary is asked for with its name, its entity \
                 types and its content";
              prompt = "resource-summary";
              from =
                {
                  name = "Black Hawk War";
                  content =
                    String
                      "The Black Hawk War was fought in 1832 between the \
                       United States and a band led by Black Hawk.";
                  entity_types = [ "Event"; "War" ];
                };
              text =
                String
                  "Create a brief, intelligent summary of this resource titled \
                   \"Black Hawk War\".\n\
                   Key entity types: Event, War\n\n\
                   Resource content:\n\
                   The Black Hawk War was fought in 1832 between the United \
                   States and a band led by Black Hawk.\n\n\
                   Write a 2-3 sentence summary that captures the key points \
                   and would help someone understand what this resource \
                   contains.";
              max_tokens = 150;
              temperature = 0.5;
            };
          Resource_summary
            {
              why =
                "with no entity types their line is empty and still there: two \
                 empty lines follow the first line";
              prompt = "resource-summary";
              from =
                {
                  name = "Black Hawk War";
                  content =
                    String
                      "The Black Hawk War was fought in 1832 between the \
                       United States and a band led by Black Hawk.";
                  entity_types = [];
                };
              text =
                String
                  "Create a brief, intelligent summary of this resource titled \
                   \"Black Hawk War\".\n\n\n\
                   Resource content:\n\
                   The Black Hawk War was fought in 1832 between the United \
                   States and a band led by Black Hawk.\n\n\
                   Write a 2-3 sentence summary that captures the key points \
                   and would help someone understand what this resource \
                   contains.";
              max_tokens = 150;
              temperature = 0.5;
            };
          Resource_summary
            {
              why = "a content of 2,000 is whole, and nothing follows it";
              prompt = "resource-summary";
              from =
                {
                  name = "Black Hawk War";
                  content =
                    Array [ Object { repeat = "a"; times = 1999 }; String "B" ];
                  entity_types = [ "Event" ];
                };
              text =
                Array
                  [
                    String
                      "Create a brief, intelligent summary of this resource \
                       titled \"Black Hawk War\".\n\
                       Key entity types: Event\n\n\
                       Resource content:\n";
                    Object { repeat = "a"; times = 1999 };
                    String
                      "B\n\n\
                       Write a 2-3 sentence summary that captures the key \
                       points and would help someone understand what this \
                       resource contains.";
                  ];
              max_tokens = 150;
              temperature = 0.5;
            };
          Resource_summary
            {
              why =
                "a content of 2,001 is cut to its first 2,000, and three full \
                 stops follow it";
              prompt = "resource-summary";
              from =
                {
                  name = "Black Hawk War";
                  content =
                    Array [ Object { repeat = "a"; times = 1999 }; String "BC" ];
                  entity_types = [ "Event" ];
                };
              text =
                Array
                  [
                    String
                      "Create a brief, intelligent summary of this resource \
                       titled \"Black Hawk War\".\n\
                       Key entity types: Event\n\n\
                       Resource content:\n";
                    Object { repeat = "a"; times = 1999 };
                    String
                      "B...\n\n\
                       Write a 2-3 sentence summary that captures the key \
                       points and would help someone understand what this \
                       resource contains.";
                  ];
              max_tokens = 150;
              temperature = 0.5;
            };
          Reference_suggestions
            {
              why = "the least a suggestions prompt holds: the title";
              prompt = "reference-suggestions";
              from = { title = "Black Hawk"; entity_type = None; stub = None };
              text =
                String
                  "For a reference titled \"Black Hawk\", suggest 3 specific, \
                   actionable next steps or related topics to explore.\n\n\
                   Answer with at most three elements, each one suggestion.";
              max_tokens = 200;
              temperature = 0.8;
            };
          Reference_suggestions
            {
              why = "an entity type follows the title, in brackets";
              prompt = "reference-suggestions";
              from =
                {
                  title = "Black Hawk";
                  entity_type = Some "Person";
                  stub = None;
                };
              text =
                String
                  "For a reference titled \"Black Hawk\" (type: Person), \
                   suggest 3 specific, actionable next steps or related topics \
                   to explore.\n\n\
                   Answer with at most three elements, each one suggestion.";
              max_tokens = 200;
              temperature = 0.8;
            };
          Reference_suggestions
            {
              why = "a stub follows the title, in quotes";
              prompt = "reference-suggestions";
              from =
                {
                  title = "Black Hawk";
                  entity_type = None;
                  stub = Some (String "A leader of the Sauk.");
                };
              text =
                String
                  "For a reference titled \"Black Hawk\" with current stub: \
                   \"A leader of the Sauk.\", suggest 3 specific, actionable \
                   next steps or related topics to explore.\n\n\
                   Answer with at most three elements, each one suggestion.";
              max_tokens = 200;
              temperature = 0.8;
            };
          Reference_suggestions
            {
              why = "with both, the entity type comes before the stub";
              prompt = "reference-suggestions";
              from =
                {
                  title = "Black Hawk";
                  entity_type = Some "Person";
                  stub = Some (String "A leader of the Sauk.");
                };
              text =
                String
                  "For a reference titled \"Black Hawk\" (type: Person) with \
                   current stub: \"A leader of the Sauk.\", suggest 3 \
                   specific, actionable next steps or related topics to \
                   explore.\n\n\
                   Answer with at most three elements, each one suggestion.";
              max_tokens = 200;
              temperature = 0.8;
            };
          Reference_suggestions
            {
              why = "an entity type that is the empty string is absent";
              prompt = "reference-suggestions";
              from =
                { title = "Black Hawk"; entity_type = Some ""; stub = None };
              text =
                String
                  "For a reference titled \"Black Hawk\", suggest 3 specific, \
                   actionable next steps or related topics to explore.\n\n\
                   Answer with at most three elements, each one suggestion.";
              max_tokens = 200;
              temperature = 0.8;
            };
          Reference_suggestions
            {
              why = "a stub that is the empty string is absent";
              prompt = "reference-suggestions";
              from =
                {
                  title = "Black Hawk";
                  entity_type = None;
                  stub = Some (String "");
                };
              text =
                String
                  "For a reference titled \"Black Hawk\", suggest 3 specific, \
                   actionable next steps or related topics to explore.\n\n\
                   Answer with at most three elements, each one suggestion.";
              max_tokens = 200;
              temperature = 0.8;
            };
          Reference_suggestions
            {
              why = "a stub of 500 is whole";
              prompt = "reference-suggestions";
              from =
                {
                  title = "Black Hawk";
                  entity_type = None;
                  stub =
                    Some
                      (Array
                         [ Object { repeat = "s"; times = 499 }; String "T" ]);
                };
              text =
                Array
                  [
                    String
                      "For a reference titled \"Black Hawk\" with current \
                       stub: \"";
                    Object { repeat = "s"; times = 499 };
                    String
                      "T\", suggest 3 specific, actionable next steps or \
                       related topics to explore.\n\n\
                       Answer with at most three elements, each one suggestion.";
                  ];
              max_tokens = 200;
              temperature = 0.8;
            };
          Reference_suggestions
            {
              why =
                "a stub of 501 is cut to its first 500, and nothing follows it";
              prompt = "reference-suggestions";
              from =
                {
                  title = "Black Hawk";
                  entity_type = None;
                  stub =
                    Some
                      (Array
                         [ Object { repeat = "s"; times = 499 }; String "TU" ]);
                };
              text =
                Array
                  [
                    String
                      "For a reference titled \"Black Hawk\" with current \
                       stub: \"";
                    Object { repeat = "s"; times = 499 };
                    String
                      "T\", suggest 3 specific, actionable next steps or \
                       related topics to explore.\n\n\
                       Answer with at most three elements, each one suggestion.";
                  ];
              max_tokens = 200;
              temperature = 0.8;
            };
          Annotation_summary
            {
              why =
                "an annotation's summary is asked for with the text before the \
                 passage, the passage, the text after, the name of the \
                 resource and the annotation's entity types";
              prompt = "annotation-summary";
              from =
                {
                  resource = "Black Hawk War";
                  before =
                    String "In the spring he crossed the river, breaking ";
                  selected = "the treaty of 1804";
                  after = String ", and the militia was called out.";
                  entity_types = [ "Event"; "Treaty" ];
                };
              text =
                String
                  "Summarize this text in context:\n\n\
                   Context before: \"In the spring he crossed the river, \
                   breaking \"\n\
                   Selected exact: \"the treaty of 1804\"\n\
                   Context after: \", and the militia was called out.\"\n\n\
                   Resource: Black Hawk War\n\
                   Entity types: Event, Treaty";
              max_tokens = 500;
              temperature = 0.5;
            };
          Annotation_summary
            {
              why =
                "with no entity types the last line is still there, and ends \
                 with the space after its colon";
              prompt = "annotation-summary";
              from =
                {
                  resource = "Black Hawk War";
                  before =
                    String "In the spring he crossed the river, breaking ";
                  selected = "the treaty of 1804";
                  after = String ", and the militia was called out.";
                  entity_types = [];
                };
              text =
                String
                  "Summarize this text in context:\n\n\
                   Context before: \"In the spring he crossed the river, \
                   breaking \"\n\
                   Selected exact: \"the treaty of 1804\"\n\
                   Context after: \", and the militia was called out.\"\n\n\
                   Resource: Black Hawk War\n\
                   Entity types: ";
              max_tokens = 500;
              temperature = 0.5;
            };
          Annotation_summary
            {
              why =
                "a passage that is the whole of its resource has nothing \
                 before it and nothing after: both are empty between their \
                 quotes";
              prompt = "annotation-summary";
              from =
                {
                  resource = "Black Hawk War";
                  before = String "";
                  selected = "the treaty of 1804";
                  after = String "";
                  entity_types = [ "Treaty" ];
                };
              text =
                String
                  "Summarize this text in context:\n\n\
                   Context before: \"\"\n\
                   Selected exact: \"the treaty of 1804\"\n\
                   Context after: \"\"\n\n\
                   Resource: Black Hawk War\n\
                   Entity types: Treaty";
              max_tokens = 500;
              temperature = 0.5;
            };
          Annotation_summary
            {
              why = "200 before the passage and 200 after it are whole";
              prompt = "annotation-summary";
              from =
                {
                  resource = "Black Hawk War";
                  before = Array [ Object { repeat = "b"; times = 200 } ];
                  selected = "the treaty of 1804";
                  after = Array [ Object { repeat = "c"; times = 200 } ];
                  entity_types = [ "Treaty" ];
                };
              text =
                Array
                  [
                    String
                      "Summarize this text in context:\n\nContext before: \"";
                    Object { repeat = "b"; times = 200 };
                    String
                      "\"\n\
                       Selected exact: \"the treaty of 1804\"\n\
                       Context after: \"";
                    Object { repeat = "c"; times = 200 };
                    String
                      "\"\n\nResource: Black Hawk War\nEntity types: Treaty";
                  ];
              max_tokens = 500;
              temperature = 0.5;
            };
          Annotation_summary
            {
              why =
                "of 201 before the passage the last 200 are in the prompt, and \
                 of 201 after it the first 200";
              prompt = "annotation-summary";
              from =
                {
                  resource = "Black Hawk War";
                  before =
                    Array [ String "a"; Object { repeat = "b"; times = 200 } ];
                  selected = "the treaty of 1804";
                  after =
                    Array [ Object { repeat = "c"; times = 200 }; String "d" ];
                  entity_types = [ "Treaty" ];
                };
              text =
                Array
                  [
                    String
                      "Summarize this text in context:\n\nContext before: \"";
                    Object { repeat = "b"; times = 200 };
                    String
                      "\"\n\
                       Selected exact: \"the treaty of 1804\"\n\
                       Context after: \"";
                    Object { repeat = "c"; times = 200 };
                    String
                      "\"\n\nResource: Black Hawk War\nEntity types: Treaty";
                  ];
              max_tokens = 500;
              temperature = 0.5;
            };
          Annotation_summary
            {
              why =
                "of a long text on each side, the 200 nearest the passage are \
                 in the prompt";
              prompt = "annotation-summary";
              from =
                {
                  resource = "Black Hawk War";
                  before =
                    Array
                      [
                        Object { repeat = "a"; times = 100 };
                        Object { repeat = "b"; times = 200 };
                      ];
                  selected = "the treaty of 1804";
                  after =
                    Array
                      [
                        Object { repeat = "c"; times = 200 };
                        Object { repeat = "d"; times = 100 };
                      ];
                  entity_types = [ "Treaty" ];
                };
              text =
                Array
                  [
                    String
                      "Summarize this text in context:\n\nContext before: \"";
                    Object { repeat = "b"; times = 200 };
                    String
                      "\"\n\
                       Selected exact: \"the treaty of 1804\"\n\
                       Context after: \"";
                    Object { repeat = "c"; times = 200 };
                    String
                      "\"\n\nResource: Black Hawk War\nEntity types: Treaty";
                  ];
              max_tokens = 500;
              temperature = 0.5;
            };
        ];
    }
