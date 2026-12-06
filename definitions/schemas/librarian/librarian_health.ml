open Xynolog_protocol_schema

let v =
  Author.schema_file "librarian" "LibrarianHealth"
    (Author.schema
       ~description:
         "The Librarian's health answer (LIBRARIAN.md § Health). Its port \
          opens last, after it has begun to take requests from the bus, so a \
          Librarian whose health answers is answering."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "kb",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:
                 "The DID of the knowledge base it serves: the one its \
                  document names, which that knowledge base said it is before \
                  the Librarian reached its stores."
               () );
           ( "actors",
             Author.schema
               ~description:"The two actors it runs, `matcher` and `gatherer`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ]
                    ~enum:
                      [ String_literal "matcher"; String_literal "gatherer" ]
                    ())
               ~min_items:2 ~unique_items:true () );
         ]
       ~required:[ "status"; "kb"; "actors" ]
       ~additional_properties:(Boolean_schema false) ())
