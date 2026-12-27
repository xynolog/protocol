open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Annotations_pdf_fragment_cases

let rfc_3778 = "http://tools.ietf.org/rfc/rfc3778"
let media_fragments = "http://www.w3.org/TR/media-frags/"

let selector ?conforms_to value : Yojson.Safe.t =
  let conforms_to =
    match conforms_to with
    | None -> []
    | Some syntax -> [ ("conformsTo", `String syntax) ]
  in
  `Assoc
    ((("type", `String "FragmentSelector") :: conforms_to)
    @ [ ("value", `String value) ])

let rectangle page (x, y, width, height) : pdf_coordinate =
  { page; x; y; width; height }

let found page box = Some (rectangle page box)

let read ?conforms_to why value rectangle : read_item =
  { why; selector = selector ?conforms_to value; rectangle }

let written why page box value =
  Written
    {
      why;
      rectangle = rectangle page box;
      selector = selector ~conforms_to:rfc_3778 value;
    }

let refused why page =
  Refused
    {
      why;
      rectangle =
        `Assoc
          [
            ("page", page);
            ("x", `Int 72);
            ("y", `Int 700);
            ("width", `Int 240);
            ("height", `Int 12);
          ];
    }

let zeros count = String.make count '0'

let v =
  Author.table "annotations" "pdf-fragment-cases" ~stamp
    {
      comment =
        "A rectangle on a page of a PDF, held in a FragmentSelector \
         (contract/W3C-SELECTORS.md, \"PDF selectors\"): the rectangle a \
         selector finds, as every implementation must read it, and the \
         selector written of a rectangle, as every implementation must write \
         it. Two implementations that read one selector differently draw its \
         rectangle in two places, or one draws it and the other draws nothing; \
         and a selector written so that none reads it is an annotation nobody \
         can draw. `functions` names what finds a rectangle, `pdfRectangle`, \
         which `read` holds, and what writes a selector, `pdfFragment`, which \
         `written` holds. Every SDK has the two, each spelled in its own \
         convention (`pdfRectangle` is pdf_rectangle), runs every case, and \
         fails on a difference. Any other implementation runs the array whose \
         direction it implements. A RECTANGLE is a PdfCoordinate \
         (definitions/schemas/client/types/pdf_coordinate.ml): the `page` it \
         is on, its lower left corner, `x` and `y`, and its `width` and \
         `height`, in PDF points from the bottom-left corner of that page, `y` \
         growing upward. RFC 3778 gives a value the names of its parameters, \
         and a `viewrect` the order of its numbers. Where those are measured \
         from, and how a value is read, is Protocol's own rule, and not the \
         RFC's, which contract/W3C-SELECTORS.md sets beside it. READ finds in \
         a `selector` the `rectangle` its `value` states, or null where it \
         states none. The selector's `conformsTo` is not read: the resource's \
         media type says what its value is read as. The value is a fragment, \
         without the `#` that marks one in a URI: pieces separated by `&`, \
         each a parameter, its name up to its first `=` and its value after \
         that. A piece with no `=` is no parameter, and is passed over. \
         Nothing is decoded: a `%` stands for itself. A parameter is found by \
         its whole name, spelled as it is here, wherever it is among the \
         others, and one given twice is read by its first. Two are read, and \
         no other. `page` is the page, a whole number in digits, the first \
         page 1 and the last 9007199254740991, PdfCoordinate's greatest. \
         `viewrect` is four numbers separated by commas: `x`, `y`, `width` and \
         `height`. A number is a minus sign or not, digits, and a point and \
         digits or not, and is read as the double nearest it; one too large to \
         read as a finite double is none. Digits are `0` to `9` alone, and \
         there is no white space, plus sign or exponent in either parameter. A \
         value that lacks one of the two, or has one that is not so, finds no \
         rectangle. WRITTEN is the `selector` written of a `rectangle`. Its \
         `conformsTo` is `http://tools.ietf.org/rfc/rfc3778`, and its `value` \
         is `page=P&viewrect=X,Y,W,H`. A number of it is written as \
         definitions/tables/json/number_cases.ml has a payload's number \
         written, but never with an exponent, which a viewrect has no form \
         for: with the fewest significant digits that read back as the same \
         double, and zeros before them or after them as far as its point; a \
         whole number with no point; and negative zero as `0`. So what is \
         written of a rectangle reads back as that rectangle. A case that \
         states `refused` in place of a selector is of a rectangle that no \
         reader would find, since its page is none that PdfCoordinate has: \
         nothing is written of it, and the call that would write it fails. An \
         SDK whose own type holds no such page refuses it where the rectangle \
         is made. NOT HELD. A rectangle with a number that is NaN or an \
         infinity is refused too, as a payload with one is \
         (contract/TRANSPORT-CONTRACT.md), and no case states one: JSON has no \
         such number. Nor does a case state negative zero, which a table's \
         JSON writes `0` too. Add a case here before changing an \
         implementation.";
      functions = [ "pdfRectangle"; "pdfFragment" ];
      read =
        [
          read ~conforms_to:rfc_3778
            "a selector as it is written finds its rectangle"
            "page=1&viewrect=72,700,240,12"
            (found 1 (72., 700., 240., 12.));
          read "one without `conformsTo` finds it too"
            "page=1&viewrect=72,700,240,12"
            (found 1 (72., 700., 240., 12.));
          read ~conforms_to:media_fragments
            "`conformsTo` is not read, so one that names another syntax \
             changes nothing"
            "page=1&viewrect=72,700,240,12"
            (found 1 (72., 700., 240., 12.));
          read "parameters come in any order" "viewrect=1,2,3,4&page=2"
            (found 2 (1., 2., 3., 4.));
          read "a parameter this rule does not read is passed over"
            "page=3&zoom=200&viewrect=1,2,3,4"
            (found 3 (1., 2., 3., 4.));
          read "a piece with no `=` is passed over, and so is an empty one"
            "chapter-2&&page=1&viewrect=1,2,3,4&"
            (found 1 (1., 2., 3., 4.));
          read
            "`page` with no `=` is no parameter, so the `page` after it is the \
             first"
            "page&page=2&viewrect=1,2,3,4"
            (found 2 (1., 2., 3., 4.));
          read "a name ends at the first `=`: the value of this page is `1=2`"
            "page=1=2&viewrect=1,2,3,4" None;
          read "a number may have a fraction, and a minus sign"
            "page=1&viewrect=1.5,-2,3,4"
            (found 1 (1.5, -2., 3., 4.));
          read "a page written with a leading zero is that page"
            "page=01&viewrect=1,2,3,4"
            (found 1 (1., 2., 3., 4.));
          read "a number may have zeros before it and after its fraction"
            "page=1&viewrect=007,-00.50,3.10,4"
            (found 1 (7., -0.5, 3.1, 4.));
          read "pages count from 1: page 0 is none" "page=0&viewrect=1,2,3,4"
            None;
          read "a page that is not digits is none" "page=a&viewrect=1,2,3,4"
            None;
          read "a page has no sign" "page=+1&viewrect=1,2,3,4" None;
          read "a page has no point" "page=1.0&viewrect=1,2,3,4" None;
          read "a page has no white space" "page= 1&viewrect=1,2,3,4" None;
          read "nothing is decoded: `%31` is no 1" "page=%31&viewrect=1,2,3,4"
            None;
          read "a fragment without a viewrect finds no rectangle" "page=1" None;
          read "a fragment without a page finds no rectangle" "viewrect=1,2,3,4"
            None;
          read "a viewrect of three numbers is none" "page=1&viewrect=1,2,3"
            None;
          read "a viewrect of five numbers is none" "page=1&viewrect=1,2,3,4,5"
            None;
          read "a viewrect's numbers have no exponent"
            "page=1&viewrect=1e2,2,3,4" None;
          read "a viewrect's number begins with a digit or a minus sign"
            "page=1&viewrect=.5,2,3,4" None;
          read "it has no plus sign" "page=1&viewrect=+1,2,3,4" None;
          read "after a minus sign comes a digit" "page=1&viewrect=-.5,2,3,4"
            None;
          read "a minus sign alone is no number" "page=1&viewrect=-,2,3,4" None;
          read "after a point comes a digit" "page=1&viewrect=1.,2,3,4" None;
          read "a number has one point at most" "page=1&viewrect=1.2.3,2,3,4"
            None;
          read "nothing parts a number's digits" "page=1&viewrect=1_000,2,3,4"
            None;
          read "a number is in decimal digits" "page=1&viewrect=0x10,2,3,4" None;
          read "a word is no number, whatever a language reads it as"
            "page=1&viewrect=1,NaN,3,Infinity" None;
          read "a viewrect has no white space" "page=1&viewrect=1, 2,3,4" None;
          read "a line feed after its last number is white space too"
            "page=1&viewrect=1,2,3,4\n" None;
          read "a parameter is found by its whole name: `xpage` is no page"
            "xpage=1&viewrect=1,2,3,4" None;
          read "a name in capitals is another" "Page=1&viewrect=1,2,3,4" None;
          read "the value is the fragment without its `#`: `#page` is no page"
            "#page=1&viewrect=1,2,3,4" None;
          read "a parameter given twice is read by its first"
            "page=2&page=3&viewrect=1,2,3,4"
            (found 2 (1., 2., 3., 4.));
          read "an empty first page is no page, though a second follows"
            "page=&page=3&viewrect=1,2,3,4" None;
          read "an empty number makes the viewrect none"
            "page=1&viewrect=1,,3,4" None;
          read "a comma after the fourth number makes a fifth, empty one"
            "page=1&viewrect=1,2,3,4," None;
          read "the last page is PdfCoordinate's greatest"
            "page=9007199254740991&viewrect=1,2,3,4"
            (found 9007199254740991 (1., 2., 3., 4.));
          read "a page beyond the last finds no rectangle"
            "page=9007199254740992&viewrect=1,2,3,4" None;
          read "a page of thirty digits finds no rectangle"
            "page=123456789012345678901234567890&viewrect=1,2,3,4" None;
          read "digits are `0` to `9` alone: an Arabic-Indic page is none"
            "page=٣&viewrect=1,2,3,4" None;
          read "and so is an Arabic-Indic number" "page=1&viewrect=٣,2,3,4" None;
          read "the greatest double there is, in digits alone"
            ("page=1&viewrect=1,2,3,17976931348623157" ^ zeros 292)
            (found 1 (1., 2., 3., 1.7976931348623157e308));
          read "a viewrect number too large to read as a finite double is none"
            ("page=1&viewrect=1,2,3," ^ String.make 400 '9')
            None;
          read "one too small for a double above 0 is 0"
            ("page=1&viewrect=0." ^ zeros 400 ^ "1,2,3,4")
            (found 1 (0., 2., 3., 4.));
          read "a recording's value finds no rectangle" "t=12.5,17" None;
          read "nor does an empty one" "" None;
        ];
      written =
        [
          written "a whole number has no point" 1 (72., 700., 240., 12.)
            "page=1&viewrect=72,700,240,12";
          written "0 is written" 1 (0., 0., 612., 792.)
            "page=1&viewrect=0,0,612,792";
          written "a fraction has the fewest digits that read back as it" 2
            (72.3, 700.44, 30.5, 11.955)
            "page=2&viewrect=72.3,700.44,30.5,11.955";
          written "however many those are" 1
            ( 0.30000000000000004,
              720.0000000000001,
              100.00000000000001,
              33.333333333333336 )
            "page=1&viewrect=0.30000000000000004,720.0000000000001,100.00000000000001,33.333333333333336";
          written "a number below 0 has a minus sign" 3 (-5., -12.5, 44., 18.)
            "page=3&viewrect=-5,-12.5,44,18";
          written "a small number has no exponent, such as a hairline's width" 1
            (0.01, 0.0001, 0.00005, 0.00001)
            "page=1&viewrect=0.01,0.0001,0.00005,0.00001";
          written "however small it is" 1
            (0.000001, 0.0000001, 0.00000025, -0.00000025)
            "page=1&viewrect=0.000001,0.0000001,0.00000025,-0.00000025";
          written "nor has a large one" 1
            (1000000., 10000000., 123456789012345., 1000000000000000.)
            "page=1&viewrect=1000000,10000000,123456789012345,1000000000000000";
          written "however large it is" 1 (1e16, 1e17, 1e20, 1e21)
            ("page=1&viewrect=1" ^ zeros 16 ^ ",1" ^ zeros 17 ^ ",1" ^ zeros 20
           ^ ",1" ^ zeros 21);
          written
            "a whole number past 2^53 has its fewest digits too, and zeros \
             after them: 2^63 is not written in its nineteen, nor 10^23 as the \
             double it is"
            1
            (9007199254740992., 9007199254740994., 9223372036854775808., 1e23)
            ("page=1&viewrect=9007199254740992,9007199254740994,9223372036854776000,1"
           ^ zeros 23);
          written
            "of a power of two, the nearest decimal of 16 digits may read back \
             as the double below it, and the next as it: 2^-24 and 2^89 have \
             16 digits, not 17"
            1 (0x1p-24, 0x1p89, 1., 1.)
            ("page=1&viewrect=0.00000005960464477539063,6189700196426902"
           ^ zeros 11 ^ ",1,1");
          written "the least double above 0, and the greatest" 1
            (5e-324, 1.7976931348623157e308, 1., 1.)
            ("page=1&viewrect=0." ^ zeros 323 ^ "5,17976931348623157"
           ^ zeros 292 ^ ",1,1");
          written "the last page" 9007199254740991 (72., 700., 240., 12.)
            "page=9007199254740991&viewrect=72,700,240,12";
          refused "pages count from 1: page 0 is none" (`Int 0);
          refused "nor is a page below it" (`Int (-1));
          refused "nor is one beyond the last" (`Int 9007199254740992);
          refused "a page is whole" (`Float 1.5);
        ];
    }
