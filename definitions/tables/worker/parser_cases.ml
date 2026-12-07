open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_parser_cases

let v =
  Author.table "worker" "parser-cases" ~stamp
    {
      comment =
        "How a worker reads a model's reply into the items it goes on to \
         anchor and store, as every worker must read it: the four motivations \
         whose reply is a list of passages (highlighting, commenting, \
         assessing, tagging) and the mentions of an entity type (linking). A \
         case is one piece of work: the whole `text` is asked about in one \
         call (the stand-in provider's limits are wide enough that the text is \
         a single piece: 1,000,000 tokens of context and of reply, at \
         3,600,000,000 output tokens an hour), the provider answers with \
         `reply`, and the worker either hands on what it `read` or is \
         `refused` with a failure, described as \
         definitions/tables/worker/failure_class_cases.ml describes one. \
         `calls` is how many times the model was asked for items. Prompts are \
         not held here. THE STAND-IN PROVIDER answers every call for items \
         with `reply`. `reply.text` is the reply's text; `reply.elements`, \
         where the reply is a JSON array, are that array's elements, and the \
         reply's text is their JSON. The provider reads the text as every \
         provider does: text that is JSON and an array hands over the array's \
         elements with `stopReason`; any other text (not JSON, JSON that is \
         not an array, no text at all) is a StructuredReadError carrying \
         `stopReason`, and never an empty array, because finding nothing is an \
         answer and reading nothing is not. The provider verifies yield \
         exactly when the case states `count`, and then answers every count \
         call with `count`, read as a reply is read (its `text`, or the JSON \
         of its `elements`, with its `stopReason`), or fails it where \
         `count.fails`. READING. A reply whose stop reason is max_tokens is \
         refused with a DeterministicJobError even when it reads as an array: \
         an array cut off part-way is still an array, and would under-report \
         in silence. A reply that was cut off (that failure, or a \
         StructuredReadError whose stop reason is max_tokens) is asked for \
         once more, the text here being too small to split, and is refused \
         when it fails again; any other unreadable reply is refused at once \
         (what becomes of a larger piece is \
         definitions/tables/worker/chunk_plan_cases.ml's, kind `descent`). Of \
         a reply that is read, each element is judged alone, and an element \
         that is not as its motivation requires is passed over and not \
         counted: it must be a JSON object (not an array, not null) whose \
         `exact` is a string; for commenting its `comment` must be a string \
         that is not blank, which is one of no characters or of white space \
         only; for assessing its `assessment` must be a string that is not \
         blank; for linking its `entityType` must be a string. `prefix` and \
         `suffix` are read only when they are strings, and nothing else an \
         element carries is read, offsets the model was never asked for among \
         it. A passage proposed twice is read twice: repeats are removed where \
         annotations are made, not here. THE FOUR MOTIVATIONS. Each passage is \
         anchored in the whole `text` by the rule of \
         definitions/tables/annotations/reconcile_cases.ml, the element's \
         `prefix` and `suffix` serving only to choose between occurrences. An \
         item is the passage as the text has it: `exact`, `start` and `end` \
         (offsets, which count the text's Unicode code points, as \
         definitions/tables/text/offset_cases.ml states the count), and the \
         text's own `prefix` and `suffix` (never the model's), with the \
         `comment` or `assessment` as written, or the `category` the tagging \
         call was for. Every passage here occurs once, in a text shorter than \
         a prefix may be, so its prefix is all the text before it and its \
         suffix all the text after it, each absent where there is none. \
         `dropped` counts the passages that could not be anchored: the model \
         proposed them, and a job counts them as errors. An `exact` of no \
         characters, or of white space only, is such a passage, for every \
         motivation alike: it is anchored nowhere, and is counted. LINKING. An \
         item is the mention as the model wrote it (`exact`, `entityType`, \
         `prefix`, `suffix`), not yet anchored: whether the text holds it is \
         settled afterwards. A mention whose `entityType` is not, character \
         for character, the `entityType` the call asked for is no item: \
         `dropped` counts those, and a job counts each as it counts a passage \
         that could not be anchored. Where the provider verifies yield, a \
         reply that was read is followed by a count call, which asks how many \
         mentions the piece holds, as structure: an array of one object whose \
         `count` is an integer, so that a model cannot answer it in words. The \
         count is the `count` of the reply's one element. A count call that \
         fails, a reply that cannot be read, one whose stop reason is \
         max_tokens (an array cut off part-way is still an array), one of no \
         element or of more than one, and one whose element is not an object \
         with a `count` that is a whole number of 0 or more (`true` is none, \
         nor is a count written as text, one below none, or a fraction), \
         answer no count. Where there is no count the check is off for the \
         piece: what was read stands, nothing is counted, and the piece is \
         counted in `unchecked`, the pieces whose check did not run. A \
         provider that verifies no yield checks no piece, and has none \
         unchecked. Otherwise, when twice the number of elements in the reply \
         is less than the count, the reply is a yield collapse (a \
         YieldCollapseError: the same call returns the same under-report, so \
         only a smaller piece can do better). A text too small to split is \
         accepted with what was found, and its `found`, `counted` and \
         `pieceChars` (the piece's length, in code points) are reported in \
         `underReported`. `counted` lists the count of each piece whose items \
         were accepted, and `countCalls` is how many count calls were made. \
         Every worker runs every case through its four passage detections and \
         its extraction of entities, in whatever language it is written. Add a \
         case here before changing an implementation.";
      cases =
        [
          Read
            {
              why =
                "a highlight is the passage alone: where it stands, and the \
                 text either side of it, are the text's own";
              motivation = Highlighting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements = [ `Assoc [ ("exact", `String "Bob") ] ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Bob";
                          start = 21;
                          end_ = 24;
                          prefix = Some "Alice went to Paris. ";
                          suffix = Some " stayed home.";
                          comment = None;
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a passage after a character outside the Basic Multilingual \
                 Plane is anchored at a count of code points: `Paris` is from \
                 16 to 21, the emoji before it being one, and the emoji is in \
                 its prefix as itself";
              motivation = Highlighting;
              text = "😀 Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements = [ `Assoc [ ("exact", `String "Paris") ] ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Paris";
                          start = 16;
                          end_ = 21;
                          prefix = Some "😀 Alice went to ";
                          suffix = Some ". Bob stayed home.";
                          comment = None;
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "offsets a model states are not read, its prefix and suffix \
                 are not stored, a suffix that is not a string is not read at \
                 all, and whatever else it adds is left behind; a passage that \
                 opens the text has no prefix";
              motivation = Highlighting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("start", `Int 99);
                            ("end", `Int 104);
                            ("prefix", `String "Bob stayed ");
                            ("suffix", `Int 7);
                            ("confidence", `Float 0.9);
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Alice";
                          start = 0;
                          end_ = 5;
                          prefix = None;
                          suffix = Some " went to Paris. Bob stayed home.";
                          comment = None;
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "an element that is no passage at all is passed over and not \
                 counted; a passage the text does not hold was proposed, and \
                 is counted as dropped";
              motivation = Highlighting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Null;
                        `String "Alice";
                        `Int 7;
                        `List [ `String "Alice" ];
                        `Assoc [ ("passage", `String "Alice") ];
                        `Assoc [ ("exact", `Int 7) ];
                        `Assoc
                          [
                            ( "exact",
                              `String
                                "Carol flew to Rome and never came back again."
                            );
                          ];
                        `Assoc [ ("exact", `String "Paris") ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Paris";
                          start = 14;
                          end_ = 19;
                          prefix = Some "Alice went to ";
                          suffix = Some ". Bob stayed home.";
                          comment = None;
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 1;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a passage proposed twice is read twice: what removes repeats \
                 is not the reading";
              motivation = Highlighting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc [ ("exact", `String "Bob") ];
                        `Assoc [ ("exact", `String "Bob") ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Bob";
                          start = 21;
                          end_ = 24;
                          prefix = Some "Alice went to Paris. ";
                          suffix = Some " stayed home.";
                          comment = None;
                          assessment = None;
                          category = None;
                        };
                      Passage
                        {
                          exact = "Bob";
                          start = 21;
                          end_ = 24;
                          prefix = Some "Alice went to Paris. ";
                          suffix = Some " stayed home.";
                          comment = None;
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why = "an empty array is an answer: the model found nothing";
              motivation = Highlighting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply = Elements { elements = []; stop_reason = "end_turn" };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items = [];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a comment is a passage and what the model says of it, as \
                 written";
              motivation = Commenting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("comment", `String "Who is she?");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Alice";
                          start = 0;
                          end_ = 5;
                          prefix = None;
                          suffix = Some " went to Paris. Bob stayed home.";
                          comment = Some "Who is she?";
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a comment that is empty, blank, missing or not text says \
                 nothing: its element is passed over and not counted";
              motivation = Commenting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice"); ("comment", `String "");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("comment", `String "   ");
                          ];
                        `Assoc [ ("exact", `String "Alice") ];
                        `Assoc
                          [ ("exact", `String "Alice"); ("comment", `Int 5) ];
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("comment", `String "He stayed.");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Bob";
                          start = 21;
                          end_ = 24;
                          prefix = Some "Alice went to Paris. ";
                          suffix = Some " stayed home.";
                          comment = Some "He stayed.";
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a comment on a passage the text does not hold is counted as \
                 dropped";
              motivation = Commenting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ( "exact",
                              `String
                                "Carol flew to Rome and never came back again."
                            );
                            ("comment", `String "Invented.");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Paris");
                            ("comment", `String "A city.");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Paris";
                          start = 14;
                          end_ = 19;
                          prefix = Some "Alice went to ";
                          suffix = Some ". Bob stayed home.";
                          comment = Some "A city.";
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 1;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "an assessment is a passage and the model's judgement of it; a \
                 passage that closes the text has no suffix";
              motivation = Assessing;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Bob stayed home.");
                            ("assessment", `String "A plain statement.");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Bob stayed home.";
                          start = 21;
                          end_ = 37;
                          prefix = Some "Alice went to Paris. ";
                          suffix = None;
                          comment = None;
                          assessment = Some "A plain statement.";
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "an element whose assessment is missing or not text is passed \
                 over and not counted";
              motivation = Assessing;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc [ ("exact", `String "Alice") ];
                        `Assoc
                          [ ("exact", `String "Alice"); ("assessment", `Int 3) ];
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("assessment", `String "Sound.");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Alice";
                          start = 0;
                          end_ = 5;
                          prefix = None;
                          suffix = Some " went to Paris. Bob stayed home.";
                          comment = None;
                          assessment = Some "Sound.";
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why = "a tag is a passage, given the category the call was for";
              motivation = Tagging;
              text = "Alice went to Paris. Bob stayed home.";
              category = Some "Issue";
              entity_type = None;
              reply =
                Elements
                  {
                    elements = [ `Assoc [ ("exact", `String "stayed home") ] ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "stayed home";
                          start = 25;
                          end_ = 36;
                          prefix = Some "Alice went to Paris. Bob ";
                          suffix = Some ".";
                          comment = None;
                          assessment = None;
                          category = Some "Issue";
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a tag on a passage of no characters, or of white space only, \
                 is counted as dropped, as one on a passage the text does not \
                 hold is, and a category the model names is not read";
              motivation = Tagging;
              text = "Alice went to Paris. Bob stayed home.";
              category = Some "Rule";
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc [ ("exact", `String "") ];
                        `Assoc [ ("exact", `String "  ") ];
                        `Assoc
                          [
                            ( "exact",
                              `String
                                "Carol flew to Rome and never came back again."
                            );
                          ];
                        `Assoc
                          [
                            ("exact", `String "Paris");
                            ("category", `String "Other");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Paris";
                          start = 14;
                          end_ = 19;
                          prefix = Some "Alice went to ";
                          suffix = Some ". Bob stayed home.";
                          comment = None;
                          assessment = None;
                          category = Some "Rule";
                        };
                    ];
                  dropped = 3;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Refused
            {
              why =
                "a reply that is not JSON is refused, with its stop reason: it \
                 is not read as nothing found. A model that finished and still \
                 cannot be read is asked about smaller pieces first, two \
                 levels down, so it is asked three times: the piece, half of \
                 it, and half of that";
              motivation = Highlighting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Text
                  { text = "I found no highlights."; stop_reason = "end_turn" };
              count = None;
              count_calls = None;
              calls = 3;
              refused =
                {
                  name = Some "StructuredReadError";
                  stop_reason = Some "end_turn";
                  aborted = None;
                  status = None;
                  salvage = None;
                  verdict = None;
                };
            };
          Refused
            {
              why =
                "a reply that is JSON but not an array is refused the same way";
              motivation = Commenting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Text { text = "{\"comments\": []}"; stop_reason = "end_turn" };
              count = None;
              count_calls = None;
              calls = 3;
              refused =
                {
                  name = Some "StructuredReadError";
                  stop_reason = Some "end_turn";
                  aborted = None;
                  status = None;
                  salvage = None;
                  verdict = None;
                };
            };
          Refused
            {
              why =
                "a reply cut off at the output budget is refused though what \
                 arrived reads as an array; it was asked for once more first";
              motivation = Assessing;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("assessment", `String "Sound.");
                          ];
                      ];
                    stop_reason = "max_tokens";
                  };
              count = None;
              count_calls = None;
              calls = 2;
              refused =
                {
                  name = Some "DeterministicJobError";
                  stop_reason = None;
                  aborted = None;
                  status = None;
                  salvage = None;
                  verdict = None;
                };
            };
          Refused
            {
              why =
                "a reply cut off in the middle of its JSON cannot be read at \
                 all: it too is asked for once more, and refused as unreadable \
                 with the stop reason that says why";
              motivation = Tagging;
              text = "Alice went to Paris. Bob stayed home.";
              category = Some "Issue";
              entity_type = None;
              reply =
                Text
                  {
                    text = "[{\"exact\": \"Alice went";
                    stop_reason = "max_tokens";
                  };
              count = None;
              count_calls = None;
              calls = 2;
              refused =
                {
                  name = Some "StructuredReadError";
                  stop_reason = Some "max_tokens";
                  aborted = None;
                  status = None;
                  salvage = None;
                  verdict = None;
                };
            };
          Refused
            {
              why = "no text at all is not an empty array";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply = Text { text = ""; stop_reason = "unknown" };
              count = None;
              count_calls = Some 0;
              calls = 1;
              refused =
                {
                  name = Some "StructuredReadError";
                  stop_reason = Some "unknown";
                  aborted = None;
                  status = None;
                  salvage = None;
                  verdict = None;
                };
            };
          Read
            {
              why =
                "a mention is read as the model wrote it, its own prefix and \
                 suffix with it: where it stands is settled afterwards";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("entityType", `String "Person");
                            ("prefix", `String "Paris. ");
                            ("suffix", `String " stayed");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = Some 0;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Bob";
                          entity_type = "Person";
                          prefix = Some "Paris. ";
                          suffix = Some " stayed";
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 0;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a mention the text does not hold is still read: only \
                 anchoring can tell";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Carol");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = Some 0;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Carol";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 0;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "an element that is not a mention is passed over; a prefix or \
                 suffix that is not text, and anything else a mention carries, \
                 is left behind";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Null;
                        `String "Alice";
                        `Assoc [ ("exact", `String "Alice") ];
                        `Assoc [ ("entityType", `String "Person") ];
                        `Assoc
                          [
                            ("exact", `Int 7); ("entityType", `String "Person");
                          ];
                        `Assoc
                          [ ("exact", `String "Alice"); ("entityType", `Int 7) ];
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                            ("prefix", `Int 3);
                            ("suffix", `Null);
                            ("start", `Int 0);
                            ("end", `Int 5);
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = Some 0;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 0;
                  under_reported = Some [];
                };
            };
          Refused
            {
              why =
                "a cut-off reply is refused before its yield is asked about: \
                 no count call is made for it";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "max_tokens";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int 1) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 0;
              calls = 2;
              refused =
                {
                  name = Some "DeterministicJobError";
                  stop_reason = None;
                  aborted = None;
                  status = None;
                  salvage = None;
                  verdict = None;
                };
            };
          Read
            {
              why =
                "two found of three counted: twice two is not less than three, \
                 and the count is reported";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int 3) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                      Mention
                        {
                          exact = "Bob";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [ 3 ];
                  unchecked = Some 0;
                  under_reported = Some [];
                };
            };
          Read
            {
              why = "exactly half the count is not a collapse";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int 4) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                      Mention
                        {
                          exact = "Bob";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [ 4 ];
                  unchecked = Some 0;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "under half the count is a collapse; a text too small to split \
                 is accepted with what was found, reported as under-reported, \
                 and not asked about again";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int 5) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                      Mention
                        {
                          exact = "Bob";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [ 5 ];
                  unchecked = Some 0;
                  under_reported =
                    Some [ { found = 2; counted = 5; piece_chars = 37 } ];
                };
            };
          Read
            {
              why =
                "the length of a piece reported as under-reported is its \
                 length in code points: 39 here, the emoji being one, where \
                 the text is 40 UTF-16 code units";
              motivation = Linking;
              text = "😀 Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int 5) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                      Mention
                        {
                          exact = "Bob";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [ 5 ];
                  unchecked = Some 0;
                  under_reported =
                    Some [ { found = 2; counted = 5; piece_chars = 39 } ];
                };
            };
          Read
            {
              why =
                "a count reply in words cannot be read as the structure it was \
                 asked for: the check is off for the piece, what was read \
                 stands, nothing is counted, and the piece is counted as \
                 unchecked";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Text
                     { text = "I cannot count them."; stop_reason = "end_turn" });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count call that fails switches the check off the same way, \
                 and the piece is counted as unchecked: a safety net's outage \
                 does not fail a healthy reading";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = Some Fails;
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count reply in words, cut off at its token limit before any \
                 number, answers no count: the piece is counted as unchecked";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Text
                     {
                       text =
                         "There are several mentions of people in this text, \
                          including";
                       stop_reason = "max_tokens";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count reply cut off at its token limit answers no count, \
                 though it reads as a whole array: an array cut off part-way \
                 is still an array";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int 3) ] ];
                       stop_reason = "max_tokens";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why = "a count reply of no element answers no count";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some (Elements { elements = []; stop_reason = "end_turn" });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count reply of two elements answers no count: which of them \
                 is the count is not said";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements =
                         [
                           `Assoc [ ("count", `Int 1) ];
                           `Assoc [ ("count", `Int 2) ];
                         ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why = "a count reply whose element is no object answers no count";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements { elements = [ `Int 3 ]; stop_reason = "end_turn" });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count written as text is no whole number, and answers no \
                 count";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `String "3") ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why = "a count below none answers no count";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int (-1)) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count that is a fraction is no whole number, and answers no \
                 count";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Float 2.5) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count of true answers no count: a truth value is no number, \
                 whatever a language makes of it";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Bool true) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 0;
                  counted = Some [];
                  unchecked = Some 1;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "a count of none is a count: it agrees with a reply that found \
                 none, and is reported";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply = Elements { elements = []; stop_reason = "end_turn" };
              count =
                Some
                  (Elements
                     {
                       elements = [ `Assoc [ ("count", `Int 0) ] ];
                       stop_reason = "end_turn";
                     });
              count_calls = Some 1;
              calls = 1;
              read =
                {
                  items = [];
                  dropped = 0;
                  counted = Some [ 0 ];
                  unchecked = Some 0;
                  under_reported = Some [];
                };
            };
          Read
            {
              why =
                "an assessment that is empty or blank says nothing, as a blank \
                 comment says nothing: its element is passed over and not \
                 counted";
              motivation = Assessing;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("assessment", `String "");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Paris");
                            ("assessment", `String " \t");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("assessment", `String "He stayed.");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Bob";
                          start = 21;
                          end_ = 24;
                          prefix = Some "Alice went to Paris. ";
                          suffix = Some " stayed home.";
                          comment = None;
                          assessment = Some "He stayed.";
                          category = None;
                        };
                    ];
                  dropped = 0;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a highlight of a passage of no characters is counted as \
                 dropped, as a tag on one is: every motivation counts it the \
                 same way";
              motivation = Highlighting;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = None;
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc [ ("exact", `String "") ];
                        `Assoc [ ("exact", `String "Bob") ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = None;
              calls = 1;
              read =
                {
                  items =
                    [
                      Passage
                        {
                          exact = "Bob";
                          start = 21;
                          end_ = 24;
                          prefix = Some "Alice went to Paris. ";
                          suffix = Some " stayed home.";
                          comment = None;
                          assessment = None;
                          category = None;
                        };
                    ];
                  dropped = 1;
                  counted = None;
                  unchecked = None;
                  under_reported = None;
                };
            };
          Read
            {
              why =
                "a mention of another entity type than the one asked for is no \
                 item, and is counted as dropped: `Place` is not what was \
                 asked for, and neither is `person`, which is not `Person` \
                 character for character";
              motivation = Linking;
              text = "Alice went to Paris. Bob stayed home.";
              category = None;
              entity_type = Some "Person";
              reply =
                Elements
                  {
                    elements =
                      [
                        `Assoc
                          [
                            ("exact", `String "Alice");
                            ("entityType", `String "Person");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Paris");
                            ("entityType", `String "Place");
                          ];
                        `Assoc
                          [
                            ("exact", `String "Bob");
                            ("entityType", `String "person");
                          ];
                      ];
                    stop_reason = "end_turn";
                  };
              count = None;
              count_calls = Some 0;
              calls = 1;
              read =
                {
                  items =
                    [
                      Mention
                        {
                          exact = "Alice";
                          entity_type = "Person";
                          prefix = None;
                          suffix = None;
                        };
                    ];
                  dropped = 2;
                  counted = Some [];
                  unchecked = Some 0;
                  under_reported = Some [];
                };
            };
        ];
    }
