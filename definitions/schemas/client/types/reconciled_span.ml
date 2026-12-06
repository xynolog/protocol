open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ReconciledSpan"
    (Author.schema ~title:"ReconciledSpan"
       ~description:
         "Where a quoted selection was found in a text, and how it was found, \
          told apart by `anchorMethod`, one of AnchorMethod's words: a fuzzy \
          match also names its search, `matchQuality`, and no other states \
          one."
       ~one_of:
         [
           Author.schema
             ~description:"The text has the words in exactly one place."
             ~unevaluated_properties:(Boolean_schema false)
             ~all_of:
               [
                 Author.schema
                   ~ref_:(Author.ref_at Text_span.v "/$defs/Members")
                   ();
                 Author.schema ~type_:[ Object ]
                   ~properties:
                     [
                       ( "anchorMethod",
                         Author.schema ~type_:[ String ]
                           ~enum:[ String_literal "unique-match" ]
                           () );
                     ]
                   ~required:[ "anchorMethod" ] ();
               ]
             ();
           Author.schema
             ~description:
               "The text has the words in more than one place, and the span is \
                the first that fits every hint the quote gave."
             ~unevaluated_properties:(Boolean_schema false)
             ~all_of:
               [
                 Author.schema
                   ~ref_:(Author.ref_at Text_span.v "/$defs/Members")
                   ();
                 Author.schema ~type_:[ Object ]
                   ~properties:
                     [
                       ( "anchorMethod",
                         Author.schema ~type_:[ String ]
                           ~enum:[ String_literal "context-recovered" ]
                           () );
                     ]
                   ~required:[ "anchorMethod" ] ();
               ]
             ();
           Author.schema
             ~description:
               "The text has the words in more than one place, and the span is \
                the first, since the quote gave no hint or none fits."
             ~unevaluated_properties:(Boolean_schema false)
             ~all_of:
               [
                 Author.schema
                   ~ref_:(Author.ref_at Text_span.v "/$defs/Members")
                   ();
                 Author.schema ~type_:[ Object ]
                   ~properties:
                     [
                       ( "anchorMethod",
                         Author.schema ~type_:[ String ]
                           ~enum:[ String_literal "first-of-many" ]
                           () );
                     ]
                   ~required:[ "anchorMethod" ] ();
               ]
             ();
           Author.schema
             ~description:
               "The text has the words nowhere, and a looser search found the \
                span: `matchQuality` names which."
             ~unevaluated_properties:(Boolean_schema false)
             ~all_of:
               [
                 Author.schema
                   ~ref_:(Author.ref_at Text_span.v "/$defs/Members")
                   ();
                 Author.schema ~type_:[ Object ]
                   ~properties:
                     [
                       ( "anchorMethod",
                         Author.schema ~type_:[ String ]
                           ~enum:[ String_literal "fuzzy-match" ]
                           () );
                       ( "matchQuality",
                         Author.schema ~ref_:(Author.ref Match_quality.v) () );
                     ]
                   ~required:[ "anchorMethod"; "matchQuality" ]
                   ();
               ]
             ();
         ]
       ~discriminator:(Author.discriminator "anchorMethod")
       ())
