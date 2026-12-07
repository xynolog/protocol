open Xynolog_protocol_schema

let v =
  Author.table_schema "kb-identity" "cases"
    (Author.schema
       ~description:
         "definitions/tables/kb_identity/cases.ml: the identity a reader \
          computes from a knowledge base's project file."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "dir",
                          Author.schema
                            ~description:
                              "The knowledge base's directory, whose name \
                               stands for a name no file gives."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "config",
                          Author.schema
                            ~description:
                              "The text of <dir>/.xynolog/config.yaml, or null \
                               when there is none."
                            ~type_:[ String; Null ] () );
                        ( "refused",
                          Author.schema
                            ~description:
                              "Whether the file does not hold to \
                               definitions/schemas/kb_identity/project_config.ml, \
                               and every reader refuses it."
                            ~type_:[ Boolean ] () );
                        ( "name",
                          Author.schema
                            ~description:
                              "The name read, or null when the file is refused."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Project_config.v
                                       "/properties/project/properties/name")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "domain",
                          Author.schema
                            ~description:
                              "The domain read, or null when no identity is \
                               declared."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Project_config.v
                                       "/properties/site/properties/domain")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "did",
                          Author.schema
                            ~description:
                              "The DID the domain names, or null when no \
                               identity is declared."
                            ~any_of:
                              [
                                Author.schema ~ref_:(Author.ref Kb_did.v) ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "resource",
                          Author.schema
                            ~description:
                              "The resource derived from the domain, the \
                               audience the gateway's tokens must carry, or \
                               null when no identity is declared."
                            ~type_:[ String; Null ] ~pattern:"^https://\\S+$" ()
                        );
                      ]
                    ~required:
                      [
                        "why";
                        "dir";
                        "config";
                        "refused";
                        "name";
                        "domain";
                        "did";
                        "resource";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
