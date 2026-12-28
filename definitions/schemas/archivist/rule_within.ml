open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "RuleWithin"
    (Author.schema
       ~description:
         "Which things of a list a change is made to: those with the `key`; or \
          those `where` a member is something; or, with neither, each."
       ~type_:[ Object ]
       ~properties:
         [
           ("list", Rule_term.name "The list.");
           ("each", Rule_term.name "What one thing of it is called.");
           ( "key",
             Author.schema ~ref_:(Author.ref Rule_term.v)
               ~description:
                 "What the thing is told apart by. Where this is absent, no \
                  thing has it."
               () );
           ( "where",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ("member", Rule_term.name "A member of the thing.");
                   ( "is",
                     Author.schema ~ref_:(Author.ref Rule_term.v)
                       ~description:"What it is." () );
                   ( "asPlace",
                     Author.schema
                       ~description:
                         "Stated where the two are storage URIs, and are the \
                          same when they are of one place."
                       ~type_:[ Boolean ] ~enum:[ Bool_literal true ] () );
                 ]
               ~required:[ "member"; "is" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "list"; "each" ]
       ~additional_properties:(Boolean_schema false) ())
