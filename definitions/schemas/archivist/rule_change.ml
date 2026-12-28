open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "RuleChange"
    (Author.schema
       ~description:
         "What becomes of one member of the state, or of a thing in one of its \
          lists."
       ~type_:[ Object ]
       ~properties:
         [
           ( "member",
             Rule_term.name "The member, each within the one before it." );
           ( "how",
             Author.schema
               ~description:
                 "`becomes`: it is the value, and is absent where the value \
                  is. `counted`: it is one more. The others are of a list: \
                  what each does is in `operations`."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "becomes";
                   String_literal "counted";
                   String_literal "keep-first";
                   String_literal "keep-last";
                   String_literal "append";
                   String_literal "remove";
                   String_literal "insert";
                   String_literal "edit";
                 ]
               () );
           ( "value",
             Author.schema ~ref_:(Author.ref Rule_term.v)
               ~description:"Of what. Absent for `counted` alone." () );
           ( "by",
             Rule_term.name
               "The member that is looked at. For a `remove` alone, and absent \
                where that is the list's key." );
           ( "under",
             Author.schema ~ref_:(Author.ref Rule_term.v)
               ~description:"The key it is inserted under. For `insert` alone."
               () );
         ]
       ~required:[ "member"; "how" ]
       ~additional_properties:(Boolean_schema false) ())
