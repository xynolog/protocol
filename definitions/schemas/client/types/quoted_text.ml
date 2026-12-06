open Xynolog_protocol_schema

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
             Author.schema
               ~description:
                 "QuotedText's members, open, for a schema that holds them and \
                  more of its own."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "exact",
                     Author.schema ~description:"The words quoted."
                       ~type_:[ String ] () );
                   ( "prefix",
                     Author.schema ~description:"The text just before them."
                       ~type_:[ String ] () );
                   ( "suffix",
                     Author.schema ~description:"The text just after them."
                       ~type_:[ String ] () );
                 ]
               ~required:[ "exact" ] () );
         ]
       ())
