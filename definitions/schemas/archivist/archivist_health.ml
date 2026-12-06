open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "ArchivistHealth"
    (Author.schema
       ~description:
         "The Archivist's liveness answer: it serves, and the actors it hosts."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "actors",
             Author.schema
               ~description:
                 "The record actors this process hosts: each of the enum's, \
                  once, in the order the enum lists them."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ]
                    ~enum:
                      [
                        String_literal "stower";
                        String_literal "browser";
                        String_literal "cloneTokenManager";
                      ]
                    ())
               ~min_items:3 ~max_items:3 ~unique_items:true () );
         ]
       ~required:[ "status"; "actors" ] ())
