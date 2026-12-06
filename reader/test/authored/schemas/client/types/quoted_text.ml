open Schema

let v =
  Author.schema_file "client/types" "QuotedText"
    (Author.schema
       ~ref_:(Author.local "/$defs/Members")
       ~title:"QuotedText"
       ~description:
         "Words of a text, as a selection quotes them: the words themselves, \
          and maybe the text just before and just after them, which tell apart \
          the places they occur."
       ~unevaluated_properties:(Boolean_schema false)
       ~defs:
         [
           ( "Members",
             Author.schema ~type_:[ Object ]
               ~description:
                 "QuotedText's members, open, for a schema that holds them and \
                  more of its own."
               ~properties:
                 [
                   ( "exact",
                     Author.schema ~type_:[ String ]
                       ~description:"The words quoted." () );
                   ( "prefix",
                     Author.schema ~type_:[ String ]
                       ~description:"The text just before them." () );
                   ( "suffix",
                     Author.schema ~type_:[ String ]
                       ~description:"The text just after them." () );
                 ]
               ~required:[ "exact" ] () );
         ]
       ())
