open Xynolog_protocol_schema

let name description =
  Author.schema ~description ~type_:[ String ] ~pattern:"^[a-z]+(-[a-z]+)*$" ()

let word =
  ( "word",
    name
      "A fact of definitions/tables/steward/words.ml, or a word that is \
       defined." )

(* What a word is said of: a variable for each thing it takes. *)
let of_variables =
  ( "of",
    Author.schema ~description:"Its variables, in order." ~type_:[ Array ]
      ~items:(Author.schema ~type_:[ String ] ~pattern:"^[a-z]$" ())
      ~min_items:1 () )

let v =
  Author.schema_file "steward" "StewardRulePart"
    (Author.schema
       ~description:
         "One part of the left side of a rule of the Steward's, or of a way \
          for a word of the rules to be so: that a word is so of some \
          variables, or that it is not."
       ~type_:[ Object ]
       ~properties:
         [
           ( "not",
             Author.schema ~description:"Stated where the word must not be so."
               ~type_:[ Boolean ] ~enum:[ Bool_literal true ] () );
           word;
           of_variables;
         ]
       ~required:[ "word"; "of" ] ~additional_properties:(Boolean_schema false)
       ())
