open Xynolog_protocol_schema

let within =
  Author.schema
    ~description:
      "The thing it is of, each list within a thing of the one before it: the \
       one that has the `key` or, with no `key`, any. Absent where it is of \
       the state."
    ~type_:[ Array ]
    ~items:
      (Author.schema ~type_:[ Object ]
         ~properties:
           [
             ("list", Rule_term.name "The list.");
             ("each", Rule_term.name "What one thing of it is called.");
             ( "key",
               Author.schema ~ref_:(Author.ref Rule_term.v)
                 ~description:
                   "What the thing is told apart by. Where this is absent, \
                    nothing is needed."
                 () );
           ]
         ~required:[ "list"; "each" ]
         ~additional_properties:(Boolean_schema false) ())
    ~min_items:1 ()

let v =
  Author.schema_file "archivist" "RuleNeed"
    (Author.schema
       ~description:
         "What must be so of the state an event comes to. Where it is not, the \
          event does not fit what came before it, and there is no state after \
          it."
       ~type_:[ Object ]
       ~properties:
         [
           ("within", within);
           ( "member",
             Rule_term.name
               "The member looked at, each within the one before it." );
           ( "its",
             Rule_term.name
               "A list within each thing of that member, all of them read as \
                one. For `takes` alone." );
           ( "how",
             Author.schema
               ~description:
                 "`is`: it is the value. `is-absent`: it is not there. The \
                  others are of a list. `has`: a thing in it has the value as \
                  its key, or the value is absent. `has-none`: no thing in it \
                  has. `takes`: no two things, of its own and of the list that \
                  is the value, have one key."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "is";
                   String_literal "is-absent";
                   String_literal "has";
                   String_literal "has-none";
                   String_literal "takes";
                 ]
               () );
           ( "value",
             Author.schema ~ref_:(Author.ref Rule_term.v)
               ~description:"Of what. Absent for `is-absent` alone." () );
         ]
       ~required:[ "member"; "how" ]
       ~additional_properties:(Boolean_schema false) ())
