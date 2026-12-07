open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Annotations_region_cases

let svg element =
  "<svg xmlns=\"http://www.w3.org/2000/svg\">" ^ element ^ "</svg>"

let rect x y width height = Some (Rect { x; y; width; height })
let point (x, y) : points_item = { x; y }
let polygon points = Some (Polygon { points = List.map point points })
let shape why element shape : shapes_item = { why; svg = svg element; shape }

let region page x y width height =
  Some ({ page; x; y; width; height } : pdf_coordinate)

let v =
  Author.table "annotations" "region-cases" ~stamp
    {
      comment =
        "The region a selector of an image or of a PDF finds, as every \
         implementation that draws one must read it, and the markup one writes \
         of a region of an image. An image is anchored by a region of its own \
         pixels, held in an SvgSelector; a PDF by a rectangle on one of its \
         pages, held in a FragmentSelector (W3C-SELECTORS.md). Two \
         implementations that read one selector differently draw its region in \
         two places, or one draws it and the other draws nothing. Each \
         implementation runs every case of the arrays whose direction it \
         implements, and fails on a difference. White space is the characters \
         U+0020, U+0009, U+000A and U+000D. SHAPES read an SvgSelector's \
         markup, `svg`, as SVG draws it, and `shape` is the region it draws, \
         in the image's own pixels from its top left, or null where it draws \
         none. The markup's first element named `rect`, `circle` or `polygon`, \
         in the order the markup has them, is the region; a markup that has \
         none draws none, and so does one whose first is no region, whatever \
         follows it. An element is found by its start tag: `<`, its name \
         exactly, then white space, `/` or `>`; an element of any other name \
         (`ellipse`, `path`, `Rect`, `rectangle`) is none of the three, and \
         the markup need not be wrapped in an `svg` element. Its attributes \
         are those of its start tag, up to the `>` that ends it, whether the \
         tag closes itself (`/>`) or an end tag follows it. An attribute is \
         its name, `=`, with white space before and after it or not, and its \
         value, between double quotes or between single quotes; it is found by \
         its whole name, so `rx` is not `x` and `stroke-width` is not `width`, \
         and its place among the others does not matter. A value is a number \
         when the whole of it is one as SVG writes one, with no white space: a \
         sign or not; then digits, with a point or not and digits after it or \
         not, or else a point and digits; then, or not, an exponent, `e` or \
         `E`, a sign or not, and digits. A unit (`px`, `%`) makes it none. A \
         rect's `x` and `y`, and a circle's `cx` and `cy`, are 0 where its \
         start tag does not have them. A rect is a region when it has a \
         `width` and a `height` each greater than 0, a circle when it has an \
         `r` greater than 0, and a polygon when its `points` lists three \
         points or more. A polygon's `points` is numbers, each separated from \
         the next by white space, by a comma, or by a comma with white space \
         before or after it, with white space before the first and after the \
         last or not; they are taken two by two, an x and then a y. An \
         attribute this rule reads whose value is no number, and `points` that \
         is not such numbers or holds an odd count of them, make the element \
         no region. No other attribute is read. WRITTEN is the markup written \
         of a region, `shape`: `<svg xmlns=\"http://www.w3.org/2000/svg\">`, \
         the region's element and `</svg>`. A rect is `<rect x=\"X\" y=\"Y\" \
         width=\"W\" height=\"H\"/>`, a circle `<circle cx=\"CX\" cy=\"CY\" \
         r=\"R\"/>` and a polygon `<polygon points=\"X1,Y1 X2,Y2 ...\"/>`, its \
         points in their order, the x and the y of each joined by a comma and \
         each point separated from the next by one space. Each number is \
         written as the shortest decimal that reads back as that number, a \
         whole number with no point and no fraction part; a number so large or \
         so small that it would be written with an exponent does not arise \
         among an image's pixels, and no case states one. What is written of a \
         region reads back as that region. FRAGMENTS read a FragmentSelector's \
         `value`, `fragment`, as RFC 3778 writes one, and `region` is the page \
         and the rectangle on it that it finds, or null where it finds none. \
         The value is the fragment without the `#` that marks one in a URI: \
         parameters separated by `&`, each a name, `=` and a value, in any \
         order. `page` is the page, a whole number in digits, the first page \
         1. `viewrect` is four numbers separated by commas, with no white \
         space: `x`, `y`, `width` and `height`, in PDF points from the \
         bottom-left corner of the page, `y` growing upward. A number of a \
         viewrect is a minus sign or not, digits, and a point and digits or \
         not. A value without a `page` parameter or a `viewrect` parameter, \
         whose page is 0 or not digits, or whose viewrect is not exactly four \
         such numbers, finds no region. No other parameter is read. How a \
         rectangle is written as a fragment is pdf-locate-cases.json's \
         `fragments`. Add a case here before changing an implementation.";
      shapes =
        [
          shape "a rect as it is written reads back as itself"
            "<rect x=\"100\" y=\"200\" width=\"150\" height=\"80\"/>"
            (rect 100. 200. 150. 80.);
          shape "a rect without `x` or `y` is at 0, 0"
            "<rect width=\"10\" height=\"20\"/>" (rect 0. 0. 10. 20.);
          shape "a rect without a `width` draws nothing"
            "<rect x=\"1\" y=\"2\" height=\"3\"/>" None;
          shape "a rect of `width` 0 draws nothing"
            "<rect x=\"1\" y=\"2\" width=\"0\" height=\"3\"/>" None;
          shape "a rect of negative `height` draws nothing"
            "<rect x=\"1\" y=\"2\" width=\"3\" height=\"-4\"/>" None;
          shape
            "a start tag followed by an end tag is read as one that closes \
             itself"
            "<rect x=\"1\" y=\"2\" width=\"3\" height=\"4\"></rect>"
            (rect 1. 2. 3. 4.);
          shape "`rx` is not `x`, though it comes first"
            "<rect rx=\"5\" x=\"1\" y=\"2\" width=\"3\" height=\"4\"/>"
            (rect 1. 2. 3. 4.);
          shape "`stroke-width` is not `width`, though it comes first"
            "<rect stroke-width=\"9\" x=\"1\" y=\"2\" width=\"3\" \
             height=\"4\"/>"
            (rect 1. 2. 3. 4.);
          shape
            "a value between single quotes is read as one between double quotes"
            "<rect x='1' y='2' width='3' height='4'/>" (rect 1. 2. 3. 4.);
          shape "white space may come before and after `=`"
            "<rect x = \"1\" y = \"2\" width = \"3\" height = \"4\"/>"
            (rect 1. 2. 3. 4.);
          shape "an `x` that is no number makes the rect no region"
            "<rect x=\"a\" y=\"2\" width=\"3\" height=\"4\"/>" None;
          shape "a unit makes a value no number"
            "<rect x=\"1px\" y=\"2\" width=\"3\" height=\"4\"/>" None;
          shape "a sign, a fraction alone and an exponent are numbers"
            "<rect x=\"-1.5\" y=\"+2.25\" width=\"3e2\" height=\".5\"/>"
            (rect (-1.5) 2.25 300. 0.5);
          {
            why = "the markup need not be wrapped in an `svg` element";
            svg = "<rect x=\"1\" y=\"2\" width=\"3\" height=\"4\"/>";
            shape = rect 1. 2. 3. 4.;
          };
          shape "names are matched exactly: `Rect` is no rect"
            "<Rect x=\"1\" y=\"2\" width=\"3\" height=\"4\"/>" None;
          shape "`rectangle` is no rect"
            "<rectangle x=\"1\" y=\"2\" width=\"3\" height=\"4\"/>" None;
          shape "a circle as it is written reads back as itself"
            "<circle cx=\"10\" cy=\"20\" r=\"5\"/>"
            (Some (Circle { cx = 10.; cy = 20.; r = 5. }));
          shape "a circle without `cx` or `cy` is centred at 0, 0"
            "<circle r=\"5\"/>"
            (Some (Circle { cx = 0.; cy = 0.; r = 5. }));
          shape "a circle of `r` 0 draws nothing"
            "<circle cx=\"10\" cy=\"20\" r=\"0\"/>" None;
          shape "a circle without an `r` draws nothing"
            "<circle cx=\"10\" cy=\"20\"/>" None;
          shape "a polygon as it is written reads back as itself"
            "<polygon points=\"0,0 10,0 10,10\"/>"
            (polygon [ (0., 0.); (10., 0.); (10., 10.) ]);
          shape "the numbers of `points` may be separated by white space alone"
            "<polygon points=\"0 0 10 0 10 10\"/>"
            (polygon [ (0., 0.); (10., 0.); (10., 10.) ]);
          shape "a comma may have white space before and after it"
            "<polygon points=\"0 , 0, 10 ,0 , 10,10\"/>"
            (polygon [ (0., 0.); (10., 0.); (10., 10.) ]);
          shape
            "runs of white space, line breaks among them, separate as one \
             space does, and may come first and last"
            "<polygon points=\" 0,0\n  10,0   10,10 \"/>"
            (polygon [ (0., 0.); (10., 0.); (10., 10.) ]);
          shape "`points` need not be the polygon's first attribute"
            "<polygon fill=\"red\" points=\"0,0 1,1 2,0\"/>"
            (polygon [ (0., 0.); (1., 1.); (2., 0.) ]);
          shape "an odd count of numbers makes the polygon no region"
            "<polygon points=\"0,0 10 10,10\"/>" None;
          shape "a number of `points` that is none makes the polygon no region"
            "<polygon points=\"0,0 1,a 2,0\"/>" None;
          shape "a polygon of two points draws nothing"
            "<polygon points=\"0,0 1,1\"/>" None;
          shape "a polygon of no points draws nothing" "<polygon points=\"\"/>"
            None;
          shape
            "the first of two shapes is the region: a circle before a polygon"
            "<circle cx=\"1\" cy=\"2\" r=\"3\"/><polygon points=\"0,0 1,1 \
             2,0\"/>"
            (Some (Circle { cx = 1.; cy = 2.; r = 3. }));
          shape "the first of two shapes is the region: a polygon before a rect"
            "<polygon points=\"0,0 1,1 2,0\"/><rect x=\"1\" y=\"2\" \
             width=\"3\" height=\"4\"/>"
            (polygon [ (0., 0.); (1., 1.); (2., 0.) ]);
          shape
            "a first shape that is no region makes the markup none, though a \
             region follows it"
            "<rect x=\"1\" y=\"2\"/><circle cx=\"1\" cy=\"2\" r=\"3\"/>" None;
          shape "an ellipse is none of the three shapes"
            "<ellipse cx=\"1\" cy=\"2\" rx=\"3\" ry=\"4\"/>" None;
          shape "a path is none of the three shapes" "<path d=\"M0 0 L1 1\"/>"
            None;
        ];
      written =
        [
          {
            why = "a rect: whole numbers have no point";
            shape = Rect { x = 100.; y = 200.; width = 150.; height = 80. };
            svg = svg "<rect x=\"100\" y=\"200\" width=\"150\" height=\"80\"/>";
          };
          {
            why = "a rect of fractions and a negative number";
            shape = Rect { x = -2.5; y = 0.5; width = 1.25; height = 3. };
            svg = svg "<rect x=\"-2.5\" y=\"0.5\" width=\"1.25\" height=\"3\"/>";
          };
          {
            why =
              "a number is the shortest decimal that reads back as it, however \
               many digits that takes";
            shape =
              Rect
                { x = 0.1; y = 0.30000000000000004; width = 0.2; height = 1. };
            svg =
              svg
                "<rect x=\"0.1\" y=\"0.30000000000000004\" width=\"0.2\" \
                 height=\"1\"/>";
          };
          {
            why = "a circle";
            shape = Circle { cx = 10.; cy = 20.5; r = 5. };
            svg = svg "<circle cx=\"10\" cy=\"20.5\" r=\"5\"/>";
          };
          {
            why =
              "a polygon: its points in their order, each x and y joined by a \
               comma, each point separated from the next by one space";
            shape =
              Polygon
                {
                  points =
                    List.map point
                      [ (0., 0.); (10.5, 0.); (10., 10.); (0., 7.) ];
                };
            svg = svg "<polygon points=\"0,0 10.5,0 10,10 0,7\"/>";
          };
        ];
      fragments =
        [
          {
            why = "a fragment as it is written finds its rectangle";
            fragment = "page=1&viewrect=72,700,240,12";
            region = region 1 72. 700. 240. 12.;
          };
          {
            why = "parameters come in any order";
            fragment = "viewrect=1,2,3,4&page=2";
            region = region 2 1. 2. 3. 4.;
          };
          {
            why = "a parameter this rule does not read is passed over";
            fragment = "page=3&zoom=200&viewrect=1,2,3,4";
            region = region 3 1. 2. 3. 4.;
          };
          {
            why = "a number may have a fraction, and a minus sign";
            fragment = "page=1&viewrect=1.5,-2,3,4";
            region = region 1 1.5 (-2.) 3. 4.;
          };
          {
            why = "a page written with a leading zero is that page";
            fragment = "page=01&viewrect=1,2,3,4";
            region = region 1 1. 2. 3. 4.;
          };
          {
            why = "pages count from 1: page 0 is none";
            fragment = "page=0&viewrect=1,2,3,4";
            region = None;
          };
          {
            why = "a page that is not digits is none";
            fragment = "page=a&viewrect=1,2,3,4";
            region = None;
          };
          {
            why = "a fragment without a viewrect finds no region";
            fragment = "page=1";
            region = None;
          };
          {
            why = "a fragment without a page finds no region";
            fragment = "viewrect=1,2,3,4";
            region = None;
          };
          {
            why = "a viewrect of three numbers is none";
            fragment = "page=1&viewrect=1,2,3";
            region = None;
          };
          {
            why = "a viewrect of five numbers is none";
            fragment = "page=1&viewrect=1,2,3,4,5";
            region = None;
          };
          {
            why = "a viewrect's numbers have no exponent";
            fragment = "page=1&viewrect=1e2,2,3,4";
            region = None;
          };
          {
            why = "a viewrect's number begins with a digit or a minus sign";
            fragment = "page=1&viewrect=.5,2,3,4";
            region = None;
          };
          {
            why = "a number has one point at most";
            fragment = "page=1&viewrect=1.2.3,2,3,4";
            region = None;
          };
          {
            why = "a viewrect has no white space";
            fragment = "page=1&viewrect=1, 2,3,4";
            region = None;
          };
          {
            why = "a parameter is found by its whole name: `xpage` is no page";
            fragment = "xpage=1&viewrect=1,2,3,4";
            region = None;
          };
          {
            why =
              "the value is the fragment without its `#`: `#page` is no page";
            fragment = "#page=1&viewrect=1,2,3,4";
            region = None;
          };
        ];
    }
