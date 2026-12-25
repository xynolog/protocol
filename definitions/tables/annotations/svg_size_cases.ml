open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Annotations_svg_size_cases

let case why ?width ?height ?view_box size : cases_item =
  let width_of, height_of = size in
  {
    why;
    width;
    height;
    view_box;
    size = { width = width_of; height = height_of };
  }

let v =
  Author.table "annotations" "svg-size-cases" ~stamp
    {
      comment =
        "The size of an SVG, in whose pixels a region of it is counted \
         (W3C-SELECTORS.md, \"Image selectors\"). An SVG holds no pixels. Its \
         size is the one HTML gives an `img` element that shows it and is \
         given no other, in CSS pixels: SVG 2 section 8.12 says what width, \
         height and ratio an SVG has of its own, and CSS Images 3 section 4.3 \
         what its size is where it lacks one of them, in the 300 by 150 pixels \
         HTML gives an image by default. Chrome and Safari work it out for \
         themselves, so this table is for a reader that is not a browser. \
         Firefox differs: it makes an SVG that states a `viewBox` and neither \
         side 300 wide. Where such an SVG is less than twice as wide as it is \
         high, a region drawn in Firefox lies elsewhere in every other reader. \
         `width`, `height` and `viewBox` are the attributes of the SVG's root \
         element, each null where it has none. A width or a height that a \
         style sheet or a `style` attribute states does not count, and neither \
         does what the SVG draws. White space is the characters U+0020, \
         U+0009, U+000A and U+000D. A number is a sign or not; then digits, \
         with a point and digits after it or not, or else a point and digits; \
         then, or not, an exponent, `e` or `E`, a sign or not, and digits. \
         Digits are `0` to `9` alone. A `width` or a `height` is a length when \
         all of it, but for white space at either end, is a number with a unit \
         after it at once, or with none. The units are `px`, `in`, `cm`, `mm`, \
         `Q`, `pt` and `pc`, in either case: a length without one is in \
         pixels, and 96 pixels are 1in, 2.54cm, 25.4mm, 101.6Q, 72pt and 6pc. \
         They are `em` and `rem` too, each the root's font size: 16 pixels \
         where the SVG states none, as in every case here. A percentage, \
         `auto` and what is no length state nothing, as an attribute that is \
         not there does. A `viewBox` states a ratio, its width to its height, \
         when it is four numbers with white space at either end or not, each \
         after the first parted from the one before by white space, by a \
         comma, or by both, or by nothing where it begins with a sign, and the \
         third, its width, and the fourth, its height, are each above 0. Any \
         other states none. An SVG that states both sides has those, whatever \
         its `viewBox`. One that states one side has the other by the ratio, \
         and without a ratio is 300 wide or 150 high. One that states neither \
         has the largest size of its ratio that is no wider than 300 and no \
         higher than 150, and without a ratio is 300 by 150. The size is not \
         rounded. A browser gives it in whole numbers, one by rounding and \
         another by dropping what follows the point, so a region drawn in one \
         can be less than a pixel out. No case says what a length is that is \
         below 0, that a function such as `calc()` gives, or whose unit is \
         another of the font's or the window's, such as `ex`, nor what a ratio \
         is under `preserveAspectRatio=\"none\"`: browsers differ on them.";
      cases =
        [
          case "both sides stated, in pixels" ~width:"300" ~height:"200"
            (300., 200.);
          case "a `viewBox` of another ratio does not change them" ~width:"300"
            ~height:"300" ~view_box:"0 0 600 400" (300., 300.);
          case "`px` is what a length without a unit is in" ~width:"300px"
            ~height:"200px" (300., 200.);
          case "an inch is 96 pixels, and 2.54 centimetres" ~width:"2in"
            ~height:"2.54cm" (192., 96.);
          case "and 25.4 millimetres" ~width:"279.4mm" ~height:"139.7mm"
            (1056., 528.);
          case "and 101.6 quarter-millimetres" ~width:"558.8Q" ~height:"279.4Q"
            (528., 264.);
          case "and 72 points, and 6 picas" ~width:"72pt" ~height:"3pc"
            (96., 48.);
          case "a unit is read in either case" ~width:"1IN" ~height:"36Pt"
            (96., 48.);
          case
            "an `em` is 16 pixels, not the nothing that would make this icon \
             150 by 150"
            ~width:"1em" ~height:"1em" ~view_box:"0 0 24 24" (16., 16.);
          case "and so is a `rem`" ~width:"10rem" ~height:"5rem" (160., 80.);
          case "a size is not rounded" ~width:"100.5" ~height:"50.25"
            (100.5, 50.25);
          case "white space around a length, a sign and an exponent"
            ~width:" +1.2e2 " ~height:"\n2E+2px\t" (120., 200.);
          case "a point needs no digit before it" ~width:".5in" ~height:"200"
            (48., 200.);
          case
            "a point with no digit after it is no number's: the width is not \
             stated"
            ~width:"120." ~height:"200" (300., 200.);
          case "white space before the unit makes it no length" ~width:"120 px"
            ~height:"200" (300., 200.);
          case "nor is a number with a unit nobody has one" ~width:"120dpi"
            ~height:"200" (300., 200.);
          case "nor are two numbers" ~width:"120 400" ~height:"200" (300., 200.);
          case "nor are digits of another script" ~width:"١٢٠" ~height:"200"
            (300., 200.);
          case "nor is an attribute with nothing in it" ~width:"" ~height:"200"
            (300., 200.);
          case "a width of 0 is stated: the SVG has none" ~width:"0"
            ~height:"200" (0., 200.);
          case "the height by the ratio, where the width alone is stated"
            ~width:"150" ~view_box:"0 0 600 400" (150., 100.);
          case "the width by the ratio, where the height alone is" ~height:"100"
            ~view_box:"0 0 600 400" (150., 100.);
          case "150 high, where the width alone is stated and there is no ratio"
            ~width:"80" (80., 150.);
          case "300 wide, where the height alone is" ~height:"80" (300., 80.);
          case "a percentage states nothing: the width is by the ratio"
            ~width:"100%" ~height:"100" ~view_box:"0 0 600 400" (150., 100.);
          case "and so does `auto`" ~width:"auto" ~height:"100"
            ~view_box:"0 0 600 400" (150., 100.);
          case
            "a `viewBox` alone gives a ratio and not a size: as high as 150, \
             where it is less than twice as wide as high"
            ~view_box:"0 0 600 400" (225., 150.);
          case "however small it is" ~view_box:"0 0 24 24" (150., 150.);
          case "as wide as 300, where it is more" ~view_box:"0 0 900 300"
            (300., 100.);
          case "both, where it is twice" ~view_box:"0 0 200 100" (300., 150.);
          case "a `viewBox` higher than it is wide" ~view_box:"0 0 300 600"
            (75., 150.);
          case "two percentages are as neither side stated" ~width:"100%"
            ~height:"100%" ~view_box:"0 0 600 400" (225., 150.);
          case "a `viewBox` with commas, and white space around it"
            ~view_box:" 0, 0,600 ,400\n" (225., 150.);
          case "a sign parts a number from the one before it"
            ~view_box:"0-10 600 400" (225., 150.);
          case "300 by 150, where nothing is stated" (300., 150.);
          case "and where two percentages are, and no `viewBox`" ~width:"100%"
            ~height:"100%" (300., 150.);
          case "a `viewBox` of three numbers gives no ratio" ~view_box:"0 0 600"
            (300., 150.);
          case "nor does one of five" ~view_box:"0 0 600 400 5" (300., 150.);
          case "nor one with two commas together" ~view_box:"0,,0,600,400"
            (300., 150.);
          case "nor one with a unit" ~view_box:"0 0 600px 400px" (300., 150.);
          case "nor one of no width" ~view_box:"0 0 0 400" (300., 150.);
          case "nor one whose width is below 0" ~view_box:"0 0 -600 400"
            (300., 150.);
          case
            "and a side is as without one, beside a `viewBox` that gives no \
             ratio"
            ~width:"120" ~view_box:"0 0 600 0" (120., 150.);
        ];
    }
