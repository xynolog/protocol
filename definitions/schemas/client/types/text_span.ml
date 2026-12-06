open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "TextSpan"
    (Author.schema
       ~ref_:(Author.local "/$defs/Members")
       ~title:"TextSpan"
       ~description:
         "A span of a text: the code points from `start` up to but not \
          including `end`, the words they are, and maybe the text just before \
          and just after them."
       ~unevaluated_properties:(Boolean_schema false)
       ~defs:
         [
           ( "Members",
             Author.schema
               ~description:
                 "TextSpan's members, open, for a schema that holds them and \
                  more of its own."
               ~all_of:
                 [
                   Author.schema ~type_:[ Object ]
                     ~properties:
                       [
                         ( "start",
                           Author.schema
                             ~description:
                               "The offset the span starts at, in Unicode code \
                                points from the text's start."
                             ~type_:[ Integer ] ~minimum:0.
                             ~maximum:9007199254740991. () );
                         ( "end",
                           Author.schema
                             ~description:
                               "The offset just past the span, in Unicode code \
                                points from the text's start."
                             ~type_:[ Integer ] ~minimum:0.
                             ~maximum:9007199254740991. () );
                       ]
                     ~required:[ "start"; "end" ] ();
                   Author.schema
                     ~ref_:(Author.ref_at Quoted_text.v "/$defs/Members")
                     ();
                 ]
               () );
         ]
       ())
