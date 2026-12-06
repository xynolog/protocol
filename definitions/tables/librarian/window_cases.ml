open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_window_cases

let v =
  Author.table "librarian" "window-cases" ~stamp
    {
      comment =
        "The text around a selection, as every implementation of the Librarian \
         must cut it: a text, what an annotation's target selects of it, a \
         window, and the text before the selection, the selection, and the \
         text after it. Every Librarian runs every case and fails on a \
         difference, in whatever language it is written. A case has one of two \
         parts, `around` or `gathered`, for the two places the Librarian cuts \
         a text around an annotation. THE CUT, which both make. A selection is \
         from a `start` to an `end`, offsets into the text that count Unicode \
         code points from its start, as specs/src/text/offset-cases.json \
         states an offset. A window says how much text to take on each side, \
         and counts code points too. `before` is the text from `start` less \
         the window, or from the start of the text where that is nearer, up to \
         `start`. `selected` is the text from `start` to `end`. `after` is the \
         text from `end` to `end` and the window, or to the end of the text \
         where that is nearer. A text with a character outside the Basic \
         Multilingual Plane is what tells this count from a count of UTF-16 \
         code units or of bytes, so the cases have such characters before, \
         inside and after a selection. WHAT A CASE STATES. `text` is the text. \
         `selector` is what the annotation's target states: one selector, or \
         several, or none where the target states no selector. `context` is \
         the answer: `before`, `selected` and `after`. WHERE THE SELECTION IS, \
         which both cuts decide by one rule. The first position selector the \
         target states is the place, wherever among its selectors it is: its \
         `start` and its `end`. A target with no position selector is placed \
         by the first quote selector it states, whose `exact` words are found \
         in the text as specs/src/annotations/reconcile-cases.json states a \
         quote is found: where the text has them once, there; where it has \
         them more than once, at the first place its `prefix` and its `suffix` \
         fit, and at the first place of all where it states neither or neither \
         fits; and where the text does not have them as written, where a \
         looser search finds them, and the selection is then the text's own \
         words. Words the text has nowhere place nothing, and neither does a \
         target that states no selector or only a selector of another kind. \
         AROUND is the cut the Librarian makes where it summarizes an \
         annotation. `window` states how much to take `before` and `after`, \
         each its own count. `refused` in place of a context says there is no \
         answer and the cut fails: a summary is of a passage, and a target \
         that nothing places has none. GATHERED is the cut in a gathered \
         context, which states it as its focus's `selected`: `before`, the \
         selection as `text`, and `after`. `window` is one count, taken on \
         both sides. A window less than 100 or more than 5000 is `refused`, \
         and nothing is cut. A target that nothing places gives no selection, \
         and the context is null: the gathered context states no `selected`, \
         and is still an answer. Add a case here before changing an \
         implementation.";
      cases =
        [
          Around
            {
              why =
                "a selection in the middle of a text, with a window on each \
                 side shorter than the text there: each side is as long as its \
                 own window";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 15);
                           ]);
                    window = { before = 6; after = 4 };
                    context =
                      { before = "quick "; selected = "brown"; after = " fox" };
                  };
            };
          Around
            {
              why = "a selection at the start of a text has nothing before it";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 0);
                             ("end", `Int 3);
                           ]);
                    window = { before = 5; after = 6 };
                    context =
                      { before = ""; selected = "The"; after = " quick" };
                  };
            };
          Around
            {
              why = "a selection at the end of a text has nothing after it";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 20);
                             ("end", `Int 25);
                           ]);
                    window = { before = 4; after = 5 };
                    context =
                      { before = "fox "; selected = "jumps"; after = "" };
                  };
            };
          Around
            {
              why =
                "a window larger than the text takes all there is on each \
                 side, and no more";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 15);
                           ]);
                    window = { before = 100; after = 100 };
                    context =
                      {
                        before = "The quick ";
                        selected = "brown";
                        after = " fox jumps";
                      };
                  };
            };
          Around
            {
              why = "a window of nothing takes the selection alone";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 15);
                           ]);
                    window = { before = 0; after = 0 };
                    context = { before = ""; selected = "brown"; after = "" };
                  };
            };
          Around
            {
              why = "a selection of the whole text has nothing on either side";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 0);
                             ("end", `Int 25);
                           ]);
                    window = { before = 5; after = 5 };
                    context =
                      {
                        before = "";
                        selected = "The quick brown fox jumps";
                        after = "";
                      };
                  };
            };
          Around
            {
              why =
                "an empty selection selects nothing, and has the text on each \
                 side of the place it is at";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 10);
                           ]);
                    window = { before = 6; after = 5 };
                    context =
                      { before = "quick "; selected = ""; after = "brown" };
                  };
            };
          Around
            {
              why =
                "an empty selection at the end of a text: an offset may be the \
                 length of the text";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 25);
                             ("end", `Int 25);
                           ]);
                    window = { before = 5; after = 5 };
                    context = { before = "jumps"; selected = ""; after = "" };
                  };
            };
          Around
            {
              why =
                "a text with nothing in it has one place, and nothing around it";
              around =
                Context
                  {
                    text = "";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 0);
                             ("end", `Int 0);
                           ]);
                    window = { before = 5; after = 5 };
                    context = { before = ""; selected = ""; after = "" };
                  };
            };
          Around
            {
              why =
                "characters outside the basic plane before the selection: each \
                 is one code point, so the selection is its own words and the \
                 window before it is 2 code points, a book and a space";
              around =
                Context
                  {
                    text = "📚📚 Ada wrote";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 3);
                             ("end", `Int 6);
                           ]);
                    window = { before = 2; after = 3 };
                    context = { before = "📚 "; selected = "Ada"; after = " wr" };
                  };
            };
          Around
            {
              why =
                "characters outside the basic plane inside the selection: a \
                 selection of 2 code points is the two books whole";
              around =
                Context
                  {
                    text = "Ada 📚📚 wrote";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 4);
                             ("end", `Int 6);
                           ]);
                    window = { before = 2; after = 2 };
                    context = { before = "a "; selected = "📚📚"; after = " w" };
                  };
            };
          Around
            {
              why =
                "characters outside the basic plane after the selection: a \
                 window of 3 code points after it is a space and the two books \
                 whole";
              around =
                Context
                  {
                    text = "Ada wrote 📚📚 here";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 4);
                             ("end", `Int 9);
                           ]);
                    window = { before = 4; after = 3 };
                    context =
                      { before = "Ada "; selected = "wrote"; after = " 📚📚" };
                  };
            };
          Around
            {
              why =
                "the length of a text is its count of code points: a selection \
                 that ends at 7 ends this text, which is 9 UTF-16 code units";
              around =
                Context
                  {
                    text = "📚 Ada 📚";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 6);
                             ("end", `Int 7);
                           ]);
                    window = { before = 3; after = 3 };
                    context = { before = "da "; selected = "📚"; after = "" };
                  };
            };
          Around
            {
              why =
                "a window larger than a text with characters outside the basic \
                 plane takes all of it, each character whole";
              around =
                Context
                  {
                    text = "📚 Ada 📚";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 2);
                             ("end", `Int 5);
                           ]);
                    window = { before = 100; after = 100 };
                    context = { before = "📚 "; selected = "Ada"; after = " 📚" };
                  };
            };
          Around
            {
              why =
                "a target that states a position selector and a quote selector \
                 of the same span is cut at the position";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`List
                           [
                             `Assoc
                               [
                                 ("type", `String "TextPositionSelector");
                                 ("start", `Int 10);
                                 ("end", `Int 15);
                               ];
                             `Assoc
                               [
                                 ("type", `String "TextQuoteSelector");
                                 ("exact", `String "brown");
                                 ("prefix", `String "quick ");
                                 ("suffix", `String " fox");
                               ];
                           ]);
                    window = { before = 6; after = 4 };
                    context =
                      { before = "quick "; selected = "brown"; after = " fox" };
                  };
            };
          Around
            {
              why =
                "a target with a quote selector and no position selector is \
                 cut where the text has its words";
              around =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "brown");
                           ]);
                    window = { before = 6; after = 4 };
                    context =
                      { before = "quick "; selected = "brown"; after = " fox" };
                  };
            };
          Around
            {
              why =
                "words the text has twice are found where the quote's suffix \
                 fits: the second place, which has the suffix beside it, and \
                 not the first, which has it more than 32 code points on";
              around =
                Context
                  {
                    text =
                      "The fox ran over the hill and far away into the dark \
                       wood. A second fox slept.";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "fox");
                             ("suffix", `String " slept");
                           ]);
                    window = { before = 7; after = 7 };
                    context =
                      {
                        before = "second ";
                        selected = "fox";
                        after = " slept.";
                      };
                  };
            };
          Around
            {
              why =
                "a quote selector whose words the text has nowhere is refused \
                 here: nothing places the annotation";
              around =
                Refused
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "purple");
                           ]);
                    window = { before = 6; after = 4 };
                    refused = true;
                  };
            };
          Around
            {
              why = "a target that states no selector is refused here";
              around =
                Refused
                  {
                    text = "The quick brown fox jumps";
                    selector = None;
                    window = { before = 6; after = 4 };
                    refused = true;
                  };
            };
          Gathered
            {
              why =
                "in a gathered context, a position selector is cut at its \
                 offsets, and a window of 100 on a shorter text takes all of \
                 it";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 15);
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The quick ";
                          selected = "brown";
                          after = " fox jumps";
                        };
                  };
            };
          Gathered
            {
              why =
                "a target that states a position selector and a quote selector \
                 of the same span gathers the one cut";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`List
                           [
                             `Assoc
                               [
                                 ("type", `String "TextPositionSelector");
                                 ("start", `Int 10);
                                 ("end", `Int 15);
                               ];
                             `Assoc
                               [
                                 ("type", `String "TextQuoteSelector");
                                 ("exact", `String "brown");
                                 ("prefix", `String "quick ");
                                 ("suffix", `String " fox");
                               ];
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The quick ";
                          selected = "brown";
                          after = " fox jumps";
                        };
                  };
            };
          Gathered
            {
              why =
                "a quote selector's words are found in the text, and the cut \
                 is around them";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "brown");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The quick ";
                          selected = "brown";
                          after = " fox jumps";
                        };
                  };
            };
          Gathered
            {
              why =
                "words found at the start of the text have nothing before them";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "The");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "";
                          selected = "The";
                          after = " quick brown fox jumps";
                        };
                  };
            };
          Gathered
            {
              why = "words found at the end of the text have nothing after them";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "jumps");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The quick brown fox ";
                          selected = "jumps";
                          after = "";
                        };
                  };
            };
          Gathered
            {
              why =
                "words the text does not have give no selection: the gathered \
                 context states none, and is not a failure";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "purple");
                           ]);
                    window = 100;
                    context = None;
                  };
            };
          Gathered
            {
              why =
                "words found after characters outside the basic plane are \
                 selected whole: where they are is counted in code points";
              gathered =
                Context
                  {
                    text = "📚📚 Ada wrote";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "Ada");
                           ]);
                    window = 100;
                    context =
                      Some
                        { before = "📚📚 "; selected = "Ada"; after = " wrote" };
                  };
            };
          Gathered
            {
              why =
                "words that are characters outside the basic plane are found \
                 and selected whole";
              gathered =
                Context
                  {
                    text = "Ada 📚📚 wrote";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "📚📚");
                           ]);
                    window = 100;
                    context =
                      Some
                        { before = "Ada "; selected = "📚📚"; after = " wrote" };
                  };
            };
          Gathered
            {
              why =
                "words found before characters outside the basic plane have \
                 them after, each whole";
              gathered =
                Context
                  {
                    text = "Ada wrote 📚📚 here";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "wrote");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "Ada ";
                          selected = "wrote";
                          after = " 📚📚 here";
                        };
                  };
            };
          Gathered
            {
              why =
                "the window around found words is 100 code points on each \
                 side: ten of the twelve runs of a book and nine digits, which \
                 are 110 UTF-16 code units";
              gathered =
                Context
                  {
                    text =
                      "📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789Ada📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "Ada");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before =
                            "📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789";
                          selected = "Ada";
                          after =
                            "📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789";
                        };
                  };
            };
          Gathered
            {
              why =
                "the window around a position is 100 code points on each side \
                 too: the position is 120 code points into this text, and 132 \
                 UTF-16 code units";
              gathered =
                Context
                  {
                    text =
                      "📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789Ada📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 120);
                             ("end", `Int 123);
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before =
                            "📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789";
                          selected = "Ada";
                          after =
                            "📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789📚123456789";
                        };
                  };
            };
          Gathered
            {
              why = "a window of 5000 is the largest a gathered context takes";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 15);
                           ]);
                    window = 5000;
                    context =
                      Some
                        {
                          before = "The quick ";
                          selected = "brown";
                          after = " fox jumps";
                        };
                  };
            };
          Gathered
            {
              why =
                "a window of 99 is less than a gathered context takes: it is \
                 refused";
              gathered =
                Refused
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 15);
                           ]);
                    window = 99;
                    refused = true;
                  };
            };
          Gathered
            {
              why =
                "a window of 5001 is more than a gathered context takes: it is \
                 refused";
              gathered =
                Refused
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextPositionSelector");
                             ("start", `Int 10);
                             ("end", `Int 15);
                           ]);
                    window = 5001;
                    refused = true;
                  };
            };
          Gathered
            {
              why =
                "words the text has twice are found where the quote's prefix \
                 fits: the second place, and not the first";
              gathered =
                Context
                  {
                    text = "The fox ran. A second fox slept.";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "fox");
                             ("prefix", `String "second ");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The fox ran. A second ";
                          selected = "fox";
                          after = " slept.";
                        };
                  };
            };
          Gathered
            {
              why =
                "words the text has twice, in a quote that states no prefix \
                 and no suffix, are found at the first place";
              gathered =
                Context
                  {
                    text = "The fox ran. A second fox slept.";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "fox");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The ";
                          selected = "fox";
                          after = " ran. A second fox slept.";
                        };
                  };
            };
          Gathered
            {
              why =
                "words the text has in another letter case are found, and the \
                 selection is the text's own words";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "TextQuoteSelector");
                             ("exact", `String "Brown");
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The quick ";
                          selected = "brown";
                          after = " fox jumps";
                        };
                  };
            };
          Gathered
            {
              why =
                "a position selector is the place wherever among the selectors \
                 it is: stated after a selector of another kind, it is still \
                 read";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`List
                           [
                             `Assoc
                               [
                                 ("type", `String "SvgSelector");
                                 ( "value",
                                   `String
                                     "<svg \
                                      xmlns=\"http://www.w3.org/2000/svg\"><rect \
                                      x=\"0\" y=\"0\" width=\"10\" \
                                      height=\"10\"/></svg>" );
                               ];
                             `Assoc
                               [
                                 ("type", `String "TextPositionSelector");
                                 ("start", `Int 10);
                                 ("end", `Int 15);
                               ];
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The quick ";
                          selected = "brown";
                          after = " fox jumps";
                        };
                  };
            };
          Gathered
            {
              why =
                "a position selector stated after a quote selector of other \
                 words is the place: the position is read before any quote";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`List
                           [
                             `Assoc
                               [
                                 ("type", `String "TextQuoteSelector");
                                 ("exact", `String "quick");
                               ];
                             `Assoc
                               [
                                 ("type", `String "TextPositionSelector");
                                 ("start", `Int 10);
                                 ("end", `Int 15);
                               ];
                           ]);
                    window = 100;
                    context =
                      Some
                        {
                          before = "The quick ";
                          selected = "brown";
                          after = " fox jumps";
                        };
                  };
            };
          Gathered
            {
              why =
                "a target that states no selector selects nothing of the text: \
                 the gathered context states no selection";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector = None;
                    window = 100;
                    context = None;
                  };
            };
          Gathered
            {
              why =
                "a selector that is neither a position nor a quote selects \
                 nothing of a text: the gathered context states no selection";
              gathered =
                Context
                  {
                    text = "The quick brown fox jumps";
                    selector =
                      Some
                        (`Assoc
                           [
                             ("type", `String "SvgSelector");
                             ( "value",
                               `String
                                 "<svg \
                                  xmlns=\"http://www.w3.org/2000/svg\"><rect \
                                  x=\"0\" y=\"0\" width=\"10\" \
                                  height=\"10\"/></svg>" );
                           ]);
                    window = 100;
                    context = None;
                  };
            };
        ];
    }
