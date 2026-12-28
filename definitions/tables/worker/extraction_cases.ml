open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_extraction_cases

let largest_pdf_bytes = 524288000

let v =
  Author.table "worker" "extraction-cases" ~stamp
    {
      comment =
        "What deriving a PDF's text comes to, document by document, as every \
         implementation of the Worker must find it: the class a document is \
         sorted into, how its text was got, the pages left unread, how many \
         pages have a run of the text placed on them, words the text has and \
         strings it has not; or the name the document is declined by. Every \
         Worker runs every case with its own reader and its own OCR engine, \
         and with no stand-in for either, in whatever language it is written. \
         THE RULE. A document is sorted into one class and read that class's \
         way. A: its pages have text of their own, which is read (`method` \
         pdf-text-layer). B: no page has text of its own, and each page's \
         images are taken out and read by OCR (ocr). C: some pages have text \
         of their own and some have none; the first are read, the images of \
         the others are read by OCR, and `unreadPages` names each page nothing \
         was read from. D: a page is a grid of cells, and is written as rows \
         (table). E: a filled form, whose fields' values are part of the text \
         (form). A document that cannot be parsed is declined as corrupt, an \
         encrypted one as encrypted, and one of more than `largestPdfBytes` \
         bytes as too-large, by its size and with none of it parsed. One whose \
         text has more than `largestTextWords` words, or more than \
         `largestTextCharacters` characters, is declined as too-large as well, \
         and need not be read past either number: a word is an entry of \
         `words` in the `lines` of a PageAnchoredText, and a character is a \
         code point, as the text's offsets count them. A scanned document \
         nothing is read from is declined as no-text-layer. A page read by OCR \
         is read in the language the resource states, which its tag names as \
         definitions/tables/locales/tag_cases.ml says, and in English where \
         the resource states none, or an empty one. Where the OCR engine has \
         no data for that language, no image is read, and none is read in \
         another language in its place: a document of class B that has an \
         image is declined as language-not-taken, and one of class C keeps the \
         text its other pages have, with each page that has none of its own in \
         `unreadPages`. A page that has text of its own is read whatever \
         language is stated. WHAT IS NOT STATED. A case states what any reader \
         of its document finds. It does not state the text whole, an offset, a \
         place on a page, how many items there are, the order two columns are \
         read in, or how sure the OCR engine was: readers differ in where a \
         space falls and in how a line is cut into runs. No case's fixture has \
         a character in its pixels, so no case has text read by OCR, and no \
         case's fixture is encrypted, so no case is declined as encrypted: \
         this table holds neither. Nor has it a document of too many words, \
         which every Worker's own tests hold its count to. READING A CASE. \
         `fixture` names a file in the directory `fixtures`, given from the \
         root of the repository. The files are kept in the repository: \
         worker/tools/fixtures/scripts/make-pdf-fixtures.py writes them, the \
         same bytes on every run, and says what is drawn on each page of each. \
         Every one of them has a case but three, which `heldBeside` names by \
         what each is: `encrypted` asks for a password, `legibleScan` is a \
         scan whose pixels are words in English, and `legibleGermanScan` is \
         one whose pixels are words in German, with letters that English does \
         not have (worker/tools/fixtures/scripts/make-legible-scan.py writes \
         both). Whoever runs the table holds a case of each beside it. A case \
         with `bytes` in place of `fixture` is of a document that is no file: \
         `utf8` is a text whose UTF-8 bytes are the document, and `length` is \
         a document of that many bytes, whatever they are (none of them is \
         read, so a runner need not make them). `language` is the language tag \
         the resource states, and a case without it is of one that states \
         none: `qaa` is a tag for private use, which names no language, so no \
         engine has data for it. A case with `declined` states the name its \
         document is declined by, and nothing else of it. Every other case \
         states what is read: `pdfClass` and `method`; `unreadPages`, the \
         pages nothing was read from, the first page being 1 (a case without \
         it has every page read, and its outcome has no such member); \
         `pagesWithItems`, how many pages have at least one item on them, an \
         item being a run of the text and its place on a page; and `words`, \
         each a whole word that can be seen on a page or in a field of the \
         form, and each found in the text. `onPage` gives, for some of those \
         words, the page the word is on: some item on that page selects a \
         stretch of the text, from its `start` to its `end`, that has the word \
         in it. `absent` gives strings none of which is found in the text: the \
         last word of one line glued to the first word of the next, or the \
         name of a field of the form that has no value. `rows`, of a document \
         with a grid, gives rows of the grid, each as its cells from the left: \
         for each row there is one line of the text on which every one of its \
         cells is found, in the order given, a line being what lies between \
         two line breaks (U+000A), or between a line break and an end of the \
         text. How a row is written on its line is not stated. Add a case here \
         before changing an implementation.";
      fixtures = "definitions/tables/worker/fixtures";
      held_beside =
        {
          encrypted = "encrypted.pdf";
          legible_scan = "legible-scan.pdf";
          legible_german_scan = "legible-german-scan.pdf";
        };
      largest_pdf_bytes;
      largest_text_words = 1500000;
      largest_text_characters = 15000000;
      cases =
        [
          Read
            {
              why =
                "one line of text on one page is read from the text the page \
                 has of its own, and an item on that page has the line's words";
              fixture = "single-line.pdf";
              language = None;
              pdf_class = A;
              method_ = Pdf_text_layer;
              pages_with_items = 1;
              words = [ "known"; "phrase"; "from"; "fixture" ];
              on_page = Some [ ("known", 1) ];
              absent = None;
              rows = None;
              unread_pages = None;
            };
          Read
            {
              why =
                "three lines on one page are all read, each line's words are \
                 in an item on that page, and the end of one line is not glued \
                 to the start of the next";
              fixture = "multi-line.pdf";
              language = None;
              pdf_class = A;
              method_ = Pdf_text_layer;
              pages_with_items = 1;
              words = [ "first"; "second"; "third"; "line"; "text" ];
              on_page = Some [ ("first", 1); ("second", 1); ("third", 1) ];
              absent = Some [ "textsecond" ];
              rows = None;
              unread_pages = None;
            };
          Read
            {
              why =
                "text on two pages is read from both and no page is left \
                 unread: the word only the first page has is in an item on the \
                 first page, and the second page's is in an item on the second";
              fixture = "multi-page.pdf";
              language = None;
              pdf_class = A;
              method_ = Pdf_text_layer;
              pages_with_items = 2;
              words = [ "content"; "page"; "one"; "two" ];
              on_page = Some [ ("one", 1); ("two", 2) ];
              absent = None;
              rows = None;
              unread_pages = None;
            };
          Read
            {
              why =
                "two columns of prose are prose and no grid: the words of both \
                 columns are read as text, in an order this table does not \
                 state, and the end of one line is not glued to the start of \
                 another";
              fixture = "multi-column.pdf";
              language = None;
              pdf_class = A;
              method_ = Pdf_text_layer;
              pages_with_items = 1;
              words = [ "left"; "right"; "column"; "line"; "one"; "two" ];
              on_page = None;
              absent = Some [ "oneleft" ];
              rows = None;
              unread_pages = None;
            };
          Read
            {
              why =
                "a page of four rows of three cells is a grid, and is got as a \
                 table: each row's cells are on one line of the text, in their \
                 order, and a cell's words are in an item on its page";
              fixture = "table.pdf";
              language = None;
              pdf_class = D;
              method_ = Table;
              pages_with_items = 1;
              words =
                [
                  "Treatment";
                  "Responders";
                  "p-value";
                  "Drug";
                  "12%";
                  "0.03";
                  "Placebo";
                  "0.88";
                ];
              on_page = Some [ ("Drug", 1) ];
              absent = None;
              rows =
                Some
                  [
                    [ "Treatment"; "Responders"; "p-value" ];
                    [ "Drug A"; "12%"; "0.03" ];
                    [ "Drug B"; "9%"; "0.21" ];
                    [ "Placebo"; "4%"; "0.88" ];
                  ];
              unread_pages = None;
            };
          Read
            {
              why =
                "a filled form's text has the value of each field that has \
                 one, beside the words drawn on the page, and a value is in an \
                 item on its field's page; a field with no value adds nothing, \
                 and its name is not in the text";
              fixture = "form.pdf";
              language = None;
              pdf_class = E;
              method_ = Form;
              pages_with_items = 1;
              words =
                [ "Policy"; "Application"; "Ada"; "Lovelace"; "$250,000"; "NY" ];
              on_page = Some [ ("Ada", 1); ("Lovelace", 1) ];
              absent = Some [ "policy.notes" ];
              rows = None;
              unread_pages = None;
            };
          Read
            {
              why =
                "a page of text and a page that is a picture of no characters: \
                 the first is read, the second is named as unread, and the \
                 method stays the first page's, OCR having read nothing";
              fixture = "mixed.pdf";
              language = None;
              pdf_class = C;
              method_ = Pdf_text_layer;
              pages_with_items = 1;
              words = [ "native"; "page"; "text" ];
              on_page = Some [ ("native", 1) ];
              absent = None;
              rows = None;
              unread_pages = Some [ 2 ];
            };
          Read
            {
              why =
                "the same document, of a resource whose language the OCR \
                 engine has no data for: the page of text is read as it is, \
                 and the picture is named as unread";
              fixture = "mixed.pdf";
              language = Some "qaa";
              pdf_class = C;
              method_ = Pdf_text_layer;
              pages_with_items = 1;
              words = [ "native"; "page"; "text" ];
              on_page = Some [ ("native", 1) ];
              absent = None;
              rows = None;
              unread_pages = Some [ 2 ];
            };
          Read
            {
              why =
                "a document whose text is its own, of a resource in such a \
                 language: no OCR is needed, so it is read as it is";
              fixture = "single-line.pdf";
              language = Some "qaa";
              pdf_class = A;
              method_ = Pdf_text_layer;
              pages_with_items = 1;
              words = [ "known"; "phrase"; "from"; "fixture" ];
              on_page = Some [ ("known", 1) ];
              absent = None;
              rows = None;
              unread_pages = None;
            };
          File_declined
            {
              why =
                "an empty page, with no text and no image, is declined as \
                 having no text layer";
              fixture = "scanned.pdf";
              language = None;
              declined = No_text_layer;
            };
          File_declined
            {
              why =
                "a page that is one image of dark bars and no characters is \
                 declined as having no text layer: its image is read by OCR, \
                 which reads nothing";
              fixture = "scanned-image.pdf";
              language = None;
              declined = No_text_layer;
            };
          File_declined
            {
              why =
                "a page that is one small JPEG image, a square of grey with no \
                 characters, is declined the same way";
              fixture = "scanned-jpeg.pdf";
              language = None;
              declined = No_text_layer;
            };
          File_declined
            {
              why =
                "the image of bars drawn smaller, and away from the corner of \
                 the page, is declined the same way";
              fixture = "scanned-placed.pdf";
              language = None;
              declined = No_text_layer;
            };
          File_declined
            {
              why =
                "two pages that draw the one image of bars are declined the \
                 same way: nothing is read from either";
              fixture = "shared-image.pdf";
              language = None;
              declined = No_text_layer;
            };
          File_declined
            {
              why =
                "an image of bars, of a resource whose language the OCR engine \
                 has no data for, is declined for that: nothing is read in \
                 another language, so nothing says whether there is a text in \
                 it";
              fixture = "scanned-image.pdf";
              language = Some "qaa";
              declined = Language_not_taken;
            };
          File_declined
            {
              why =
                "an empty page of a resource in such a language has no image \
                 that would be read in it, and is declined as having no text \
                 layer";
              fixture = "scanned.pdf";
              language = Some "qaa";
              declined = No_text_layer;
            };
          File_declined
            {
              why =
                "a resource whose language is empty states none, so the image \
                 of bars is read in English, and there is nothing to read in \
                 it";
              fixture = "scanned-image.pdf";
              language = Some "";
              declined = No_text_layer;
            };
          File_declined
            {
              why =
                "a hundred and sixty pages of a hundred thousand letters each \
                 are declined as too large: no page has much to read, and the \
                 text has few words, but it has sixteen million characters";
              fixture = "long-text.pdf";
              language = None;
              declined = Too_large;
            };
          Bytes_declined
            {
              why = "bytes that are no PDF are declined as corrupt";
              bytes = Utf8 { utf8 = "not a pdf at all" };
              declined = Corrupt;
            };
          Bytes_declined
            {
              why =
                "a document one byte over the bound is declined as too large, \
                 by its size alone";
              bytes = Length { length = largest_pdf_bytes + 1 };
              declined = Too_large;
            };
        ];
    }
