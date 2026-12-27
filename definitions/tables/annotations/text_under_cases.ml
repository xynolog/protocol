open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Annotations_text_under_cases

(* A run of a text: where it starts and ends, its page, and its box there. *)
let run start end_ page (x, y, width, height) =
  `Assoc
    [
      ("start", `Int start);
      ("end", `Int end_);
      ("page", `Int page);
      ("x", `Int x);
      ("y", `Int y);
      ("width", `Int width);
      ("height", `Int height);
    ]

let anchored text items =
  `Assoc [ ("text", `String text); ("items", `List items) ]

let rect page (x, y, width, height) : pdf_coordinate =
  { page; x; y; width; height }

(* Page 1 has "Hello world again" over "Second line", and page 2 has
   "Elsewhere", where page 1 has "Hello". *)
let two_pages =
  anchored "Hello world again\nSecond line\nElsewhere"
    [
      run 0 5 1 (72, 700, 30, 12);
      run 6 11 1 (106, 700, 32, 12);
      run 12 17 1 (142, 700, 30, 12);
      run 18 24 1 (72, 680, 38, 12);
      run 25 29 1 (114, 680, 22, 12);
      run 30 39 2 (72, 700, 50, 12);
    ]

(* One line, with two characters outside the Basic Multilingual Plane. *)
let outside_the_bmp =
  anchored "😀 Hello 𝑥 world"
    [
      run 0 1 1 (72, 700, 12, 12);
      run 2 7 1 (88, 700, 30, 12);
      run 8 9 1 (122, 700, 8, 12);
      run 10 15 1 (134, 700, 32, 12);
    ]

(* One line, whose second run ends one past the end of the text. *)
let past_the_end =
  anchored "Hello world"
    [ run 0 5 1 (72, 700, 30, 12); run 6 12 1 (106, 700, 32, 12) ]

let v =
  Author.table "annotations" "text-under-cases" ~stamp
    {
      comment =
        "The text a rectangle on a page has under it, as every implementation \
         must answer it. A person annotates a PDF by drawing a rectangle on \
         one of its pages, and the annotation quotes the text under it \
         (contract/W3C-SELECTORS.md, \"Paired with a TextQuoteSelector\"), so \
         two implementations that answer differently quote one rectangle as \
         two passages. It is the other direction of \
         definitions/tables/annotations/pdf_locate_cases.ml, and ANCHORED TEXT \
         is what that table says it is: a `text` and its `items`, each a run \
         of the text, from its `start` up to but not including its `end`, with \
         the `page` it is on and its box there, `x`, `y`, `width` and `height` \
         in PDF points from the bottom-left corner of the page, `y` growing \
         upward. `rect` is a rectangle measured as the items are, and the \
         answer is `under`, the text under it, or `refused` and which refusal. \
         REFUSED. The anchored text is held to itself before a rectangle is \
         laid on it, as definitions/tables/annotations/builder_cases.ml holds \
         it before a span is: every run's `start` and `end` must be two whole \
         numbers, with `start` at least 0, `end` at least `start`, and `end` \
         at most the length in code points of the text. A text with a run that \
         is not is refused whole (`item-out-of-range`), whether the rectangle \
         covers that run, another or none: the runs are what say where the \
         text is on a page, and one that is no stretch of it shows that they \
         do not index it, so that the words found by any of them may be the \
         wrong ones. COVERED. A run is covered when it is on the rectangle's \
         page and at least half of its area is in the rectangle: the width the \
         two share times the height they share is at least 0.5 x the run's \
         `width` x its `height`. Where they share no width or no height the \
         run is not covered, so a run of no area never is. It is half because \
         a rectangle is drawn by hand: it runs over the edges of the lines \
         above and below the ones it is meant for, and clips a word it is not \
         meant for. QUOTED. The covered runs are taken in the order of their \
         `start`, whatever order `items` has them in, and each is quoted \
         whole, the part outside the rectangle too. Between one and the next \
         stands what the text has between the `end` of the first and the \
         `start` of the next, where that is nothing or only white space: the \
         document's own spacing. Where it is anything else, the rectangle \
         missed it, and one space (U+0020) stands for it. White space at the \
         two ends of the whole is dropped. Where no run is covered, `under` is \
         empty, and an annotation of the rectangle has no quote. NUMBERS are \
         IEEE 754 doubles, and every step of the arithmetic here comes out \
         exact. White space is what Unicode gives the White_Space property; no \
         case rests on U+0085 or U+FEFF, about which implementations disagree. \
         No case has two runs that share a character of the text. What an \
         offset counts is held by a table of its own, \
         definitions/tables/text/offset_cases.ml; some texts here have a \
         character outside the Basic Multilingual Plane, which is one code \
         point and two UTF-16 code units, so that a count of code units fails \
         them. Add a case here before changing an implementation.";
      cases =
        [
          Answered
            {
              why = "a rectangle drawn loosely around one run has its text";
              anchored = two_pages;
              rect = rect 1 (104., 698., 36., 16.);
              under = "world";
            };
          Answered
            {
              why = "between two runs of a line stands what the text has there";
              anchored = two_pages;
              rect = rect 1 (70., 698., 70., 16.);
              under = "Hello world";
            };
          Answered
            {
              why = "between two lines stands the line break the text has";
              anchored = two_pages;
              rect = rect 1 (70., 675., 110., 40.);
              under = "Hello world again\nSecond line";
            };
          Answered
            {
              why =
                "only the runs of the rectangle's page are under it: at the \
                 same place on page 1 are other words";
              anchored = two_pages;
              rect = rect 2 (70., 695., 60., 20.);
              under = "Elsewhere";
            };
          Answered
            {
              why =
                "a rectangle over a part of the page with no run has no text";
              anchored = two_pages;
              rect = rect 1 (72., 400., 100., 20.);
              under = "";
            };
          Answered
            {
              why =
                "a run with exactly half of its area in the rectangle is \
                 covered: 15 of the 30 points of `Hello`";
              anchored = two_pages;
              rect = rect 1 (87., 698., 53., 16.);
              under = "Hello world";
            };
          Answered
            {
              why =
                "a run with a little less than half is not: 14 of the 30 \
                 points";
              anchored = two_pages;
              rect = rect 1 (88., 698., 52., 16.);
              under = "world";
            };
          Answered
            {
              why =
                "it is the area that counts, and not each side: with 7 of the \
                 10 points of both runs' height, 24 of the 30 of `Hello`'s \
                 width are 56 hundredths of it, and 28 of the 40 of `world`'s \
                 are 49";
              anchored =
                anchored "Hello world"
                  [
                    run 0 5 1 (72, 700, 30, 10);
                    run 6 11 1 (106, 700, 40, 10);
                  ];
              rect = rect 1 (78., 703., 56., 20.);
              under = "Hello";
            };
          Answered
            {
              why =
                "a line the rectangle only grazes is left out: 1 of its 12 \
                 points of height";
              anchored = two_pages;
              rect = rect 1 (70., 660., 200., 41.);
              under = "Second line";
            };
          Answered
            {
              why =
                "a line the rectangle has most of is quoted: 8 of its 12 \
                 points of height";
              anchored = two_pages;
              rect = rect 1 (70., 660., 200., 48.);
              under = "Hello world again\nSecond line";
            };
          Answered
            {
              why =
                "a run is quoted whole or not at all: here one run is a whole \
                 line, and a rectangle over 70 of its 100 points has every \
                 word of it";
              anchored =
                anchored "The quick brown fox"
                  [ run 0 19 1 (72, 700, 100, 12) ];
              rect = rect 1 (70., 698., 72., 16.);
              under = "The quick brown fox";
            };
          Answered
            {
              why =
                "a word the rectangle only clips is left out, and one space \
                 stands for it: 5 of the 38 points of `Second`";
              anchored = two_pages;
              rect = rect 1 (105., 675., 75., 40.);
              under = "world again line";
            };
          Answered
            {
              why =
                "words between two covered runs that the rectangle misses are \
                 not quoted: down the left of two lines, one space stands for \
                 the rest of the first";
              anchored =
                anchored "one two three\nfour five six"
                  [
                    run 0 3 1 (72, 700, 28, 12);
                    run 4 7 1 (104, 700, 26, 12);
                    run 8 13 1 (134, 700, 46, 12);
                    run 14 18 1 (72, 680, 28, 12);
                    run 19 23 1 (104, 680, 26, 12);
                    run 24 27 1 (134, 680, 26, 12);
                  ];
              rect = rect 1 (60., 675., 42., 40.);
              under = "one four";
            };
          Answered
            {
              why =
                "runs that touch in the text are joined with nothing between \
                 them, as where a word is cut in two at a change of font";
              anchored =
                anchored "again"
                  [ run 0 3 1 (72, 700, 18, 12); run 3 5 1 (90, 700, 12, 12) ];
              rect = rect 1 (70., 698., 40., 16.);
              under = "again";
            };
          Answered
            {
              why =
                "the runs are quoted in the text's order, whatever order \
                 `items` has them in and wherever they are on the page";
              anchored =
                anchored "beta alpha"
                  [
                    run 5 10 1 (72, 700, 30, 12);
                    run 0 4 1 (110, 700, 24, 12);
                  ];
              rect = rect 1 (70., 698., 70., 16.);
              under = "beta alpha";
            };
          Answered
            {
              why = "white space at the two ends is dropped, here a run's own";
              anchored = anchored "  Hello  " [ run 0 9 1 (72, 700, 40, 12) ];
              rect = rect 1 (70., 698., 50., 16.);
              under = "Hello";
            };
          Answered
            {
              why =
                "an ideographic space (U+3000) is white space: between two \
                 runs it stands as the text has it, and at the end it is \
                 dropped";
              anchored =
                anchored "東京\u{3000}大阪\u{3000}"
                  [ run 0 2 1 (72, 700, 24, 12); run 3 6 1 (108, 700, 36, 12) ];
              rect = rect 1 (70., 698., 80., 16.);
              under = "東京\u{3000}大阪";
            };
          Answered
            {
              why = "a run of no width is under no rectangle";
              anchored =
                anchored "a b"
                  [ run 0 1 1 (72, 700, 8, 12); run 2 3 1 (90, 700, 0, 12) ];
              rect = rect 1 (70., 698., 40., 16.);
              under = "a";
            };
          Answered
            {
              why =
                "a run after a character outside the Basic Multilingual Plane \
                 is quoted whole: its offsets count that character once";
              anchored = outside_the_bmp;
              rect = rect 1 (86., 698., 34., 16.);
              under = "Hello";
            };
          Answered
            {
              why =
                "such a character is quoted itself, with the space the text \
                 has after it";
              anchored = outside_the_bmp;
              rect = rect 1 (70., 698., 50., 16.);
              under = "😀 Hello";
            };
          Answered
            {
              why = "runs on both sides of one are joined over it";
              anchored = outside_the_bmp;
              rect = rect 1 (86., 698., 82., 16.);
              under = "Hello 𝑥 world";
            };
          Answered
            {
              why =
                "one space stands for the text a rectangle misses, which \
                 begins and ends where the offsets say";
              anchored =
                anchored "😀 Hello 𝑥 world"
                  [
                    run 0 1 1 (72, 700, 12, 12);
                    run 10 15 1 (72, 680, 32, 12);
                  ];
              rect = rect 1 (70., 675., 40., 40.);
              under = "😀 world";
            };
          Answered
            {
              why =
                "a run that starts and ends in one place is a stretch of the \
                 text, with nothing in it, and is no reason to refuse";
              anchored =
                anchored "a b"
                  [ run 0 1 1 (72, 700, 8, 12); run 3 3 1 (90, 700, 8, 12) ];
              rect = rect 1 (70., 698., 14., 16.);
              under = "a";
            };
          Refused
            {
              why =
                "a run that ends past the end of the text is no stretch of it: \
                 the text is 11 code points long, and the run of `world` ends \
                 at 12";
              anchored = past_the_end;
              rect = rect 1 (104., 698., 36., 16.);
              refused = "item-out-of-range";
            };
          Refused
            {
              why =
                "the whole text is refused, and not only that run: here the \
                 rectangle covers `Hello` alone, whose own run is a stretch of \
                 the text";
              anchored = past_the_end;
              rect = rect 1 (70., 698., 34., 16.);
              refused = "item-out-of-range";
            };
          Refused
            {
              why =
                "it is refused where the rectangle covers no run, and not \
                 answered with no text";
              anchored = past_the_end;
              rect = rect 2 (70., 698., 34., 16.);
              refused = "item-out-of-range";
            };
          Refused
            {
              why = "a run given backwards is no stretch of the text either";
              anchored =
                anchored "Hello world"
                  [
                    run 0 5 1 (72, 700, 30, 12);
                    run 11 6 1 (106, 700, 32, 12);
                  ];
              rect = rect 1 (70., 698., 34., 16.);
              refused = "item-out-of-range";
            };
          Refused
            {
              why =
                "the end of the text is counted in code points: this one is 7 \
                 of them and 8 UTF-16 code units long, and its second run ends \
                 at 8";
              anchored =
                anchored "😀 Hello"
                  [ run 0 1 1 (72, 700, 12, 12); run 2 8 1 (88, 700, 30, 12) ];
              rect = rect 1 (86., 698., 34., 16.);
              refused = "item-out-of-range";
            };
        ];
    }
