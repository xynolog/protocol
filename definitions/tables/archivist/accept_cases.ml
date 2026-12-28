open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_accept_cases

let anchored_text = Definitions_schemas.Page_anchored_text.media_type
let description = Definitions_schemas.Get_resource_response.media_type

(* What each case's resource holds. *)

let held name rel media_type : representations_item = { name; rel; media_type }
let display = held "the display" Display
let the_text = held "the text" Anchored_text anchored_text

(* A paper that says as much as a resource can: a picture of it, what it was
   made from and its text. *)
let unread =
  [
    display "application/pdf";
    held "the picture" Thumbnail "image/png";
    held "the page" Source "text/html";
  ]

let paper = unread @ [ the_text ]

(* A drawing's picture, in a type every browser shows. *)
let picture =
  [
    display "image/png";
    held "the other" Other "image/webp";
    held "the drawing" Source "application/vnd.apple.drawing";
    held "the smaller" Optimized "image/webp";
  ]

(* A scan, in a type few browsers show. *)
let scan = [ display "image/tiff"; held "the smaller" Optimized "image/webp" ]

(* Two of its files are told apart by nothing but which is first. *)
let twice =
  [
    display "image/png";
    held "the first" Other "image/webp";
    held "the second" Other "image/webp";
  ]

let note = [ display "text/markdown" ]
let spelled = [ display "Text/HTML; Charset=UTF-8" ]

(* Files in what a client of descriptions asks for. *)
let json = [ display "application/json" ]
let linked = [ display description ]

(* A read's [Accept], and what it is answered. *)

let given why representations accept given : cases_item =
  { why; representations; accept; answer = Given { given } }

let described why representations accept : cases_item =
  { why; representations; accept; answer = Described }

let refused why representations accept refused : cases_item =
  { why; representations; accept; answer = Refused { refused } }

(* A header that is not written as one is no header, though what is written
   well in it asks for the picture. *)
let unwritten why accept = given why paper accept "the display"

let no_preference =
  [
    given "no Accept" paper [] "the display";
    given "an empty one" paper [ "" ] "the display";
    given "a list of nothing" paper [ "," ] "the display";
    given "whatever there is" paper [ "*/*" ] "the display";
  ]

(* What browsers send, as MDN's list of default values has it. *)
let from_browsers =
  let page =
    "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"
  in
  let picture_of_chrome =
    "image/jxl,image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8"
  and picture_of_firefox =
    "image/avif,image/jxl,image/webp,image/png,image/svg+xml,image/*;q=0.8,*/*;q=0.5"
  in
  [
    given "a page, as Firefox and Safari ask for one: the paper has one" paper
      [ page ] "the page";
    given "a page, as Chrome asks for one" paper
      [
        "text/html,application/xhtml+xml,application/xml;q=0.9,image/jxl,image/avif,image/webp,image/apng,*/*;q=0.8,application/signed-exchange;v=b3;q=0.7";
      ]
      "the page";
    given "a page, of what has none" note [ page ] "the display";
    given "a picture, as Chrome asks for one: the display is one" picture
      [ picture_of_chrome ] "the display";
    given "a picture, as Firefox asks for one: the display is one" picture
      [ picture_of_firefox ] "the display";
    given
      "a picture, as Firefox asks for one: it prefers the smaller to a type it \
       does not name"
      scan [ picture_of_firefox ] "the smaller";
    given "a picture, of a paper" paper [ picture_of_chrome ] "the picture";
    given "a film, of what is none" paper
      [
        "video/webm,video/ogg,video/*;q=0.9,application/ogg;q=0.7,audio/*;q=0.6,*/*;q=0.5";
      ]
      "the display";
    given "a style sheet, of what is none" paper [ "text/css,*/*;q=0.1" ]
      "the display";
  ]

let texts =
  [
    given "the text" paper [ anchored_text ] "the text";
    given "a type in capitals" paper [ "IMAGE/PNG" ] "the picture";
    refused "the text, of a paper nobody has read" unread [ anchored_text ]
      Not_yet;
    refused "the text, of a type whose text is its bytes" note [ anchored_text ]
      No_such_type;
    refused "the text, of a type that has none" picture [ anchored_text ]
      No_such_type;
    given "the text, or else anything" paper
      [ anchored_text ^ ", */*;q=0.1" ]
      "the text";
    given "the text, or else anything, of a paper nobody has read" unread
      [ anchored_text ^ ", */*;q=0.1" ]
      "the display";
    given "a type the display and the text both have" paper [ "application/*" ]
      "the display";
    given "the same, and not the display's own" paper
      [ "application/*, application/pdf;q=0" ]
      "the text";
    refused "the same, of a paper nobody has read" unread
      [ "application/*, application/pdf;q=0" ]
      Not_yet;
    refused "no text, of a paper nobody has read" unread
      [ "application/pdf;q=0, " ^ anchored_text ^ ";q=0" ]
      No_such_type;
    refused "JSON, which no text is said to be" paper [ "application/json" ]
      No_such_type;
  ]

let descriptions =
  let library = description ^ ", application/json" in
  [
    described "the description" paper [ description ];
    described "the description, of what has no text" note [ description ];
    described "the description, as jsonld.js asks for one" paper [ library ];
    described
      "the description, as jsonld.js asks for one, of what is JSON: it comes \
       before a file as well liked"
      json [ library ];
    described "the description, as RDFLib asks for one" json
      [ description ^ ", application/json;q=0.9, */*;q=0.1" ];
    described "the description, as PyLD asks for one" paper
      [
        description
        ^ ", application/json;q=0.8, text/html;q=0.5, \
           application/xhtml+xml;q=0.5";
      ];
    given
      "a context, as PyLD asks for one: it writes the profile without \
       quotation marks, so a file that is one is given, not what describes it"
      linked
      [
        description ^ ";profile=http://www.w3.org/ns/json-ld#context, "
        ^ description
        ^ ", application/json;q=0.8, text/html;q=0.5, \
           application/xhtml+xml;q=0.5";
      ]
      "the display";
    described "the description, in a profile: it is not compared" paper
      [ description ^ {|;profile="http://www.w3.org/ns/anno.jsonld"|} ];
    described "the description, where the text is not there yet" unread
      [ anchored_text ^ ", " ^ description ^ ";q=0.1" ];
    given "the paper, where the description is liked less" paper
      [ "application/pdf, " ^ description ^ ";q=0.9" ]
      "the display";
    refused "whatever is of its kind: it is given only by name" note
      [ "application/*" ] No_such_type;
    refused "anything but the description, of what has none else" note
      [ description ^ ";q=0" ]
      No_such_type;
    described "a type the display has too: a checksum names the display" linked
      [ description ];
    given "whatever there is, of what is in the description's type" linked
      [ "*/*" ] "the display";
  ]

let weights =
  [
    given "the one that weighs more" paper
      [ "application/pdf;q=0.5, image/png;q=0.8" ]
      "the picture";
    given "by a thousandth" paper
      [ "application/pdf;q=0.998, image/png;q=0.999" ]
      "the picture";
    given "two that weigh the same: which is named first says nothing" paper
      [ "image/png, application/pdf" ]
      "the display";
    given "the same, neither the display: what each is for says it" picture
      [ "image/webp" ] "the smaller";
    given "the same, both for one thing: the first the description lists" twice
      [ "image/webp" ] "the first";
    given "a type weighs what is said of it, not what is said of its kind" paper
      [ "*/*;q=0.3, image/*;q=0.9, image/png;q=0.2" ]
      "the display";
    given "a kind weighs what is said of it, not what is said of all" paper
      [ "*/*;q=0.9, application/*;q=0.1, text/*;q=0.2" ]
      "the picture";
    given "a type said twice weighs the more of the two" paper
      [ "image/png;q=0.2, application/pdf;q=0.5, image/png;q=0.9" ]
      "the picture";
    given "the same, the more said first" paper
      [ "image/png;q=0.9, application/pdf;q=0.5, image/png;q=0.2" ]
      "the picture";
    given "whatever there is but the display: what each is for says it" paper
      [ "*/*, application/pdf;q=0" ]
      "the page";
    refused "a picture, of what has none" note [ "image/*" ] No_such_type;
    refused "nothing at all" paper [ "*/*;q=0" ] No_such_type;
  ]

let parameters =
  [
    given "a type's parameters are not compared" paper
      [ "text/html;level=1, */*;q=0.1" ]
      "the page";
    given "nor are a representation's, nor its capitals" spelled
      [ "text/html;charset=iso-8859-1" ]
      "the display";
    given "the weight, before another parameter" paper
      [ "application/pdf;q=0.1;version=2, image/png;q=0.5" ]
      "the picture";
    given "the weight, in capitals" paper
      [ "application/pdf;Q=0.1, image/png;Q=0.5" ]
      "the picture";
    given "what looks like a range and a weight, between quotation marks" paper
      [ {|application/pdf;note="a, \"b/c\";q=1";q=0.1, image/png;q=0.5|} ]
      "the picture";
  ]

let as_written =
  [
    given "spaces and tabs about its commas and semicolons" paper
      [ "application/pdf ; q=0.1 ,\timage/png" ]
      "the picture";
    given "commas with nothing between them" paper
      [ ", image/png,, application/pdf;q=0.5," ]
      "the picture";
    given "a semicolon with nothing after it" paper
      [ "image/png;, application/pdf;q=0.5" ]
      "the picture";
    given "a weight of no decimals after its point" paper
      [ "image/png;q=1., application/pdf;q=0." ]
      "the picture";
    given "a 1 and a 0 of three decimals" paper
      [ "image/png;q=1.000, application/pdf;q=0.000" ]
      "the picture";
    given "two lines, which are one list" paper
      [ "application/pdf;q=0.5"; "image/png" ]
      "the picture";
    unwritten "no slash" [ "image/png, *" ];
    unwritten "one subtype of every type" [ "image/png, */png" ];
    unwritten "a space before the slash" [ "image /png" ];
    unwritten "nothing after the slash" [ "image/png, image/" ];
    unwritten "no comma between two" [ "image/png image/webp" ];
    unwritten "a parameter with no value" [ "image/png;level" ];
    unwritten "spaces about an equals sign" [ "image/png;q = 0.5" ];
    unwritten "a quotation mark alone" [ {|image/png;note="a|} ];
    unwritten "a weight with nothing before its point" [ "image/png;q=.5" ];
    unwritten "a weight of four decimals" [ "image/png;q=0.1234" ];
    unwritten "a weight above 1" [ "image/png;q=1.001" ];
    unwritten "a weight below 0" [ "image/png;q=-1" ];
    unwritten "a weight between quotation marks" [ {|image/png;q="0.5"|} ];
    unwritten "two weights" [ "image/png;q=0.5;q=0.6" ];
    unwritten "two lines, one written well" [ "image/png"; "image/png;q=2" ];
  ]

let v =
  Author.table "archivist" "accept-cases" ~stamp
    {
      comment =
        "Which of a resource's representations a read of its bytes is given \
         that names none by its `checksum`: what contract/TRANSPORT-HTTP.md § \
         Which representation is answered says, read by read. A case is what \
         the resource holds, in the order its description lists it, the value \
         of each `Accept` line the read carries, and its answer: the \
         representation it is `given`, by the case's name for it; that it is \
         `described`, which is to say given the resource's description; or the \
         `code` of the 406 it is `refused` with. An anchored text here was \
         read from the display's present bytes: no description lists another. \
         Every case's resource has a display. The Archivist, which does this \
         for every reader, runs every case, and so does the gateway, which \
         passes the read and the answer on. Add a case here before changing \
         the Archivist.";
      cases =
        no_preference @ from_browsers @ texts @ descriptions @ weights
        @ parameters @ as_written;
    }
