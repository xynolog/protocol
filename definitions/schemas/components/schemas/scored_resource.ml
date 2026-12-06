open Xynolog_protocol_schema

let v =
  Author.component "ScoredResource"
    (Author.schema
       ~description:
         "A resource returned by a search, carrying its relevance score and \
          the reason it matched."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Resource_descriptor.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "score",
                   Author.schema
                     ~description:
                       "Relevance score assigned by the matcher; higher is a \
                        better candidate."
                     ~type_:[ Number ] () );
                 ( "matchReason",
                   Author.schema
                     ~description:"Human-readable reason for the match."
                     ~type_:[ String ] () );
               ]
             ();
         ]
       ())
