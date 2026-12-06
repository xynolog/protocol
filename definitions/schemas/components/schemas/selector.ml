open Xynolog_protocol_schema

let v =
  Author.component "Selector"
    (Author.schema
       ~description:
         "One W3C selector: a way of finding a segment of a resource. Tell \
          them apart by `type`, which is required on each and single-valued."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Text_position_selector.v) ();
           Author.schema ~ref_:(Author.ref Text_quote_selector.v) ();
           Author.schema ~ref_:(Author.ref Svg_selector.v) ();
           Author.schema ~ref_:(Author.ref Fragment_selector.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("TextPositionSelector", Text_position_selector.v);
                ("TextQuoteSelector", Text_quote_selector.v);
                ("SvgSelector", Svg_selector.v);
                ("FragmentSelector", Fragment_selector.v);
              ]
            "type")
       ())
