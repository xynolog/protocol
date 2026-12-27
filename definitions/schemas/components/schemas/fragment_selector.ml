open Xynolog_protocol_schema

let v =
  Author.component "FragmentSelector"
    (Author.schema
       ~description:
         "W3C Web Annotation FragmentSelector: a part of a PDF, named by RFC \
          3778's parameters `page` and `viewrect`, or of audio or video, named \
          by a Media Fragments fragment. A `viewrect` here is measured from \
          the page's bottom left corner, and not from the top left as in the \
          RFC (contract/W3C-SELECTORS.md). The resource's media type says \
          which of the two its value is read as, whether or not `conformsTo` \
          does."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "FragmentSelector" ]
               () );
           ( "value",
             Author.schema
               ~description:
                 "The fragment, without its '#' (e.g., \
                  'page=1&viewrect=100,200,50,30' of a PDF, 't=12.5,17' of \
                  audio or video)"
               ~type_:[ String ]
               ~examples:
                 [
                   `String "page=1&viewrect=100,200,50,30"; `String "t=12.5,17";
                 ]
               () );
           ( "conformsTo",
             Author.schema
               ~description:"URI identifying the fragment syntax specification"
               ~type_:[ String ]
               ~examples:
                 [
                   `String "http://tools.ietf.org/rfc/rfc3778";
                   `String "http://www.w3.org/TR/media-frags/";
                 ]
               () );
         ]
       ~required:[ "type"; "value" ] ())
