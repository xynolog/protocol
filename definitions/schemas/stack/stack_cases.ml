open Xynolog_protocol_schema

let v =
  Author.table_schema "stack" "cases"
    (Author.schema
       ~description:
         "definitions/tables/stack/cases.ml: a launcher document, read against \
          the schema each case names, and whether it is accepted or where and \
          why it is refused."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"PatchAccepted"
                          ~description:"A fixture, patched, that is accepted."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "schema",
                                Author.schema
                                  ~description:
                                    "The schema the document is read against."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "Browser";
                                      String_literal "Inference";
                                      String_literal "Issuer";
                                      String_literal "KnowledgeIndex";
                                      String_literal "ProjectConfig";
                                      String_literal "StackKnowledgeBase";
                                      String_literal "VectorStore";
                                      String_literal "WorkerPool";
                                    ]
                                  () );
                              ( "base",
                                Author.schema
                                  ~description:
                                    "A file of the launcher's fixtures."
                                  ~type_:[ String ] ~pattern:"^\\S+\\.yaml$" ()
                              );
                              ( "patch",
                                Author.schema
                                  ~comment:
                                    "A JSON merge patch (RFC 7396) applied to \
                                     the base: JSON, as it is given."
                                  () );
                              ( "verdict",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "accepted" ]
                                  () );
                            ]
                          ~required:
                            [ "why"; "schema"; "base"; "patch"; "verdict" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"PatchRefused"
                          ~description:"A fixture, patched, that is refused."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "schema",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/schema")
                                  () );
                              ( "base",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/base")
                                  () );
                              ( "patch",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/patch")
                                  () );
                              ( "verdict",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "refused" ]
                                  () );
                              ( "at",
                                Author.schema
                                  ~description:
                                    "The JSON pointer of the value refused."
                                  ~type_:[ String ]
                                  ~pattern:"^(/([^~/]|~[01])*)+$" () );
                              ( "reason",
                                Author.schema
                                  ~description:"Why the value is refused."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "unknown-field";
                                      String_literal "missing-required";
                                      String_literal "wrong-type";
                                      String_literal "not-allowed";
                                      String_literal "exactly-one";
                                    ]
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "schema";
                              "base";
                              "patch";
                              "verdict";
                              "at";
                              "reason";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"DocumentAccepted"
                          ~description:"A document that is accepted."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "schema",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/schema")
                                  () );
                              ( "document",
                                Author.schema
                                  ~description:"The document, as YAML text."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "verdict",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "accepted" ]
                                  () );
                            ]
                          ~required:[ "why"; "schema"; "document"; "verdict" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"DocumentRefused"
                          ~description:"A document that is refused."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "schema",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/schema")
                                  () );
                              ( "document",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/2/properties/document")
                                  () );
                              ( "verdict",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "refused" ]
                                  () );
                              ( "at",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/at")
                                  () );
                              ( "reason",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/reason")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "schema";
                              "document";
                              "verdict";
                              "at";
                              "reason";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
