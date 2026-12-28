open Xynolog_protocol_schema

let name description =
  Author.schema ~description ~type_:[ String ]
    ~pattern:"^@?[a-zA-Z]+([.]@?[a-zA-Z]+)*$" ()

let v =
  Author.schema_file "archivist" "RuleTerm"
    (Author.schema
       ~description:
         "A value that a rule of definitions/tables/archivist/event_rules.ml \
          reads."
       ~type_:[ Object ]
       ~properties:
         [
           ( "reads",
             Author.schema
               ~description:
                 "What it reads: the `event`, its `payload`, or the thing the \
                  rule has `added`; the `id` of what the stream is of; or \
                  nothing, where it is the `value` stated here."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "event";
                   String_literal "payload";
                   String_literal "added";
                   String_literal "id";
                   String_literal "value";
                 ]
               () );
           ( "member",
             name
               "The member read, each within the one before it. Absent where \
                it is the whole." );
           ( "its",
             name
               "A member of that member, which may be absent: then this is \
                absent." );
           ( "value",
             Author.schema ~comment:"A value of a member of the state." () );
           ( "as",
             Author.schema
               ~description:"The word that is said of it, where one is."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "agent";
                   String_literal "or-empty";
                   String_literal "or-none";
                 ]
               () );
         ]
       ~required:[ "reads" ] ~additional_properties:(Boolean_schema false) ())
