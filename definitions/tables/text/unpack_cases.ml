open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Text_unpack_cases

(* A run of a text: where it starts and ends, its page, and its box there. *)
let item start end_ page (x, y, width, height) =
  `Assoc
    [
      ("start", `Int start);
      ("end", `Int end_);
      ("page", `Int page);
      ("x", x);
      ("y", y);
      ("width", width);
      ("height", height);
    ]

(* A text that was read, with what is said of how. *)
let read text items how =
  `Assoc
    ([
       ("kind", `String "extracted");
       ("text", `String text);
       ("items", `List items);
     ]
    @ how)

let text_layer =
  [ ("method", `String "pdf-text-layer"); ("pdfClass", `String "A") ]

let v =
  Author.table "text" "unpack-cases" ~stamp
    {
      comment =
        "What the file of an anchored text unpacks to, as every implementation \
         that reads one must unpack it, and the files it must refuse. An \
         anchored text is the text of a resource's display with the place of \
         each of its words. Its file is JSON of the shape PageAnchoredText \
         (definitions/schemas/components/schemas/page_anchored_text.ml), which \
         packs the words in lines, so that what the words of a line share is \
         written once. A reader works with an ExtractionOutcome: the text with \
         an item for each word, or a decline. `packed` is the file, as the \
         text its UTF-8 bytes are. UNPACKED. A file with `declined` unpacks to \
         the decline for that reason. One with `text` unpacks to the text that \
         was read: its `text`, `method`, `pdfClass`, `ocrConfidence` and \
         `unreadPages` are as the file has them, each absent where the file \
         does not have it, and its `items` are one for each word, line by line \
         and word by word in the file's order, with nothing sorted. Of a line \
         `{p, y, h, words}`, a word `[x, width, start, end]` is the item with \
         those four, whose `page` is `p`, whose `y` is `y` and whose `height` \
         is `h`. REFUSED. A file is taken whole or refused whole, and a \
         refusal is the reader's own failure, of the kind its other failures \
         are. A file is refused that is no JSON; that is not of the shape, a \
         member the shape does not name being a fault as a missing one is; or \
         that has a word which is no stretch of its text. A word's `start` and \
         `end` are whole numbers, `start` at least 0, and `end` greater than \
         `start` and no greater than the number of code points in the text. So \
         whoever has unpacked a file can cut the words of every item out of \
         its text. NUMBERS are IEEE 754 doubles, compared by value, and one is \
         whole when its value is, however it is written: `6.0` is 6. NOT HELD. \
         A page or a count written with a fraction (`1.0`), which some \
         languages' decoders take for a whole number and others refuse \
         (contract/TRANSPORT-CONTRACT.md); and bytes that are not UTF-8, which \
         no `packed` can be. What an offset counts is held by a table of its \
         own, definitions/tables/text/offset_cases.ml; some texts here have a \
         character outside the Basic Multilingual Plane, which is one code \
         point and two UTF-16 code units, so that a count of code units fails \
         them. Add a case here before changing an implementation.";
      cases =
        [
          Unpacked
            {
              why =
                "each word of a line is an item, with the page, the `y` and \
                 the height of its line";
              packed =
                {|{"text":"Hello world",|}
                ^ {|"lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5],[106,32,6,11]]}],|}
                ^ {|"method":"pdf-text-layer","pdfClass":"A"}|};
              unpacked =
                read "Hello world"
                  [
                    item 0 5 1 (`Int 72, `Int 700, `Int 30, `Int 12);
                    item 6 11 1 (`Int 106, `Int 700, `Int 32, `Int 12);
                  ]
                  text_layer;
            };
          Unpacked
            {
              why =
                "the items are in the file's order, line by line and word by \
                 word, and are not sorted: here a line of page 2 is before one \
                 of page 1, whose words are in another order than the text's";
              packed =
                {|{"text":"beta alpha\nGamma",|}
                ^ {|"lines":[{"p":2,"y":688.5,"h":10.25,"words":[[72,36,11,16]]},|}
                ^ {|{"p":1,"y":700,"h":12,"words":[[72,30,5,10],[110,24,0,4]]}],|}
                ^ {|"method":"pdf-text-layer","pdfClass":"A"}|};
              unpacked =
                read "beta alpha\nGamma"
                  [
                    item 11 16 2 (`Int 72, `Float 688.5, `Int 36, `Float 10.25);
                    item 5 10 1 (`Int 72, `Int 700, `Int 30, `Int 12);
                    item 0 4 1 (`Int 110, `Int 700, `Int 24, `Int 12);
                  ]
                  text_layer;
            };
          Unpacked
            {
              why =
                "a number is what it comes to, however it is written: an \
                 offset written `6.0` is 6";
              packed =
                {|{"text":"Hello world",|}
                ^ {|"lines":[{"p":1,"y":700.0,"h":12.0,|}
                ^ {|"words":[[72.5,30.25,0.0,5.0],[106.0,32.0,6.0,11.0]]}],|}
                ^ {|"method":"pdf-text-layer","pdfClass":"A"}|};
              unpacked =
                read "Hello world"
                  [
                    item 0 5 1 (`Float 72.5, `Int 700, `Float 30.25, `Int 12);
                    item 6 11 1 (`Int 106, `Int 700, `Int 32, `Int 12);
                  ]
                  text_layer;
            };
          Unpacked
            {
              why =
                "an offset counts code points: the last word ends at 15, where \
                 the text does, which is 17 UTF-16 code units long";
              packed =
                {|{"text":"😀 Hello 𝑥 world",|}
                ^ {|"lines":[{"p":1,"y":700,"h":12,|}
                ^ {|"words":[[72,12,0,1],[88,30,2,7],[122,8,8,9],[134,32,10,15]]}],|}
                ^ {|"method":"pdf-text-layer","pdfClass":"A"}|};
              unpacked =
                read "😀 Hello 𝑥 world"
                  [
                    item 0 1 1 (`Int 72, `Int 700, `Int 12, `Int 12);
                    item 2 7 1 (`Int 88, `Int 700, `Int 30, `Int 12);
                    item 8 9 1 (`Int 122, `Int 700, `Int 8, `Int 12);
                    item 10 15 1 (`Int 134, `Int 700, `Int 32, `Int 12);
                  ]
                  text_layer;
            };
          Unpacked
            {
              why =
                "what the file says of how the text was read is carried as it \
                 is";
              packed =
                {|{"text":"Invoice 42",|}
                ^ {|"lines":[{"p":1,"y":700,"h":12,"words":[[72,44,0,7],[120,14,8,10]]}],|}
                ^ {|"method":"pdf-text-layer","pdfClass":"C",|}
                ^ {|"ocrConfidence":{"mean":91.5,"lowConfidenceWords":1,"totalWords":2},|}
                ^ {|"unreadPages":[2,5]}|};
              unpacked =
                read "Invoice 42"
                  [
                    item 0 7 1 (`Int 72, `Int 700, `Int 44, `Int 12);
                    item 8 10 1 (`Int 120, `Int 700, `Int 14, `Int 12);
                  ]
                  [
                    ("method", `String "pdf-text-layer");
                    ("pdfClass", `String "C");
                    ( "ocrConfidence",
                      `Assoc
                        [
                          ("mean", `Float 91.5);
                          ("lowConfidenceWords", `Int 1);
                          ("totalWords", `Int 2);
                        ] );
                    ("unreadPages", `List [ `Int 2; `Int 5 ]);
                  ];
            };
          Unpacked
            {
              why =
                "what the file does not say is absent, and is made neither \
                 null nor empty";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5]]}],"method":"ocr"}|};
              unpacked =
                read "Hello"
                  [ item 0 5 1 (`Int 72, `Int 700, `Int 30, `Int 12) ]
                  [ ("method", `String "ocr") ];
            };
          Unpacked
            {
              why =
                "a text somebody wrote out unpacks as one a machine read does, \
                 and its `method` says which it is";
              packed =
                {|{"text":"Dear Sir","lines":[{"p":1,"y":700,"h":12,"words":[[72,24,0,4],[100,18,5,8]]}],"method":"transcribed"}|};
              unpacked =
                read "Dear Sir"
                  [
                    item 0 4 1 (`Int 72, `Int 700, `Int 24, `Int 12);
                    item 5 8 1 (`Int 100, `Int 700, `Int 18, `Int 12);
                  ]
                  [ ("method", `String "transcribed") ];
            };
          Unpacked
            {
              why =
                "a text with no line has no item: `items` is empty, and is \
                 there";
              packed =
                {|{"text":"Hello","lines":[],"method":"pdf-text-layer","pdfClass":"A"}|};
              unpacked = read "Hello" [] text_layer;
            };
          Unpacked
            {
              why = "a decline unpacks to the decline for the same reason";
              packed = {|{"declined":"no-text-layer"}|};
              unpacked =
                `Assoc
                  [
                    ("kind", `String "declined");
                    ("declined", `String "no-text-layer");
                  ];
            };
          Refused
            {
              why = "a file cut short is no JSON";
              packed =
                {|{"text":"Hello world","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5],[106|};
            };
          Refused
            {
              why = "a file is a text or a decline, and this is neither";
              packed = {|{"method":"ocr"}|};
            };
          Refused
            {
              why = "no file is both";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5]]}],"method":"ocr","declined":"corrupt"}|};
            };
          Refused
            {
              why = "a text says how it was read, and this one does not";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5]]}]}|};
            };
          Refused
            {
              why =
                "a method that is none of ExtractionMethod's is refused, and \
                 not carried";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5]]}],"method":"guesswork"}|};
            };
          Refused
            {
              why = "so is a reason that is none of ExtractionDeclinedReason's";
              packed = {|{"declined":"unreadable"}|};
            };
          Refused
            {
              why =
                "a member the shape does not name is refused, and not read past";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5]]}],"method":"ocr","language":"en"}|};
            };
          Refused
            {
              why = "a word is four numbers, and this one has three";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0]]}],"method":"ocr"}|};
            };
          Refused
            {
              why = "the first page is 1";
              packed =
                {|{"text":"Hello","lines":[{"p":0,"y":700,"h":12,"words":[[72,30,0,5]]}],"method":"ocr"}|};
            };
          Refused
            {
              why = "an offset is a whole number";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,4.5]]}],"method":"ocr"}|};
            };
          Refused
            {
              why = "no word starts before the text";
              packed =
                {|{"text":"Hello","lines":[{"p":1,"y":700,"h":12,"words":[[72,30,-1,5]]}],"method":"ocr"}|};
            };
          Refused
            {
              why =
                "no word ends past the text's end, which is counted in code \
                 points: the last ends at 16, and the text is 15 code points \
                 and 17 UTF-16 code units long";
              packed =
                {|{"text":"😀 Hello 𝑥 world",|}
                ^ {|"lines":[{"p":1,"y":700,"h":12,|}
                ^ {|"words":[[72,12,0,1],[88,30,2,7],[122,8,8,9],[134,32,10,16]]}],|}
                ^ {|"method":"ocr"}|};
            };
          Refused
            {
              why = "a word ends after it starts";
              packed =
                {|{"text":"Hello world",|}
                ^ {|"lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5],[106,32,11,6]]}],|}
                ^ {|"method":"ocr"}|};
            };
          Refused
            {
              why = "a word has at least one character";
              packed =
                {|{"text":"Hello world",|}
                ^ {|"lines":[{"p":1,"y":700,"h":12,"words":[[72,30,0,5],[106,32,6,6]]}],|}
                ^ {|"method":"ocr"}|};
            };
        ];
    }
