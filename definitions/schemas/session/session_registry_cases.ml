open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "registry-cases"
    (Author.schema
       ~description:
         "definitions/tables/session/registry_cases.ml: whether two endpoints \
          are one place, the order a registry shows a knowledge base's open \
          resources in, what activating a knowledge base does, what signing \
          out of one and removing one do, and what a registry does when \
          another context writes what it keeps."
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
                        ( "one",
                          Author.schema ~ref_:(Author.ref Kb_endpoint.v) () );
                        ( "other",
                          Author.schema ~ref_:(Author.ref Kb_endpoint.v) () );
                        ( "samePlace",
                          Author.schema
                            ~description:"Whether the two are one place."
                            ~type_:[ Boolean ] () );
                      ]
                    ~required:[ "why"; "one"; "other"; "samePlace" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "openResourceOrder",
             Author.schema
               ~description:
                 "How a registry orders a knowledge base's open resources."
               ~type_:[ Array ]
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
                        ( "open",
                          Author.schema
                            ~description:
                              "The resources open in the knowledge base, each \
                               as definitions/tables/session/stored.ml's \
                               `openResource` keeps it."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Open_resource.v)
                                 ())
                            () );
                        ( "shown",
                          Author.schema
                            ~description:
                              "The resources' ids, in the order the registry \
                               shows them."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~ref_:(Author.ref Resource_id.v) ())
                            () );
                      ]
                    ~required:[ "why"; "open"; "shown" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "activations",
             Author.schema
               ~description:
                 "What activating a knowledge base does, by whether the \
                  registry holds an entry of it."
               ~type_:[ Array ]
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
                        ( "registered",
                          Author.schema
                            ~description:
                              "The ids of the knowledge bases the registry \
                               holds, in its order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "active",
                          Author.schema
                            ~description:
                              "The active knowledge base's id, as the registry \
                               keeps it under `activeKey`, or null when none \
                               is active."
                            ~type_:[ String; Null ] ~min_length:1 () );
                        ( "activates",
                          Author.schema
                            ~description:
                              "A knowledge base's id, as the registry keeps it."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "refused",
                          Author.schema
                            ~description:
                              "Whether the activation is refused, with the \
                               SDK's own error, which names the id."
                            ~type_:[ Boolean ] () );
                        ( "activeAfter",
                          Author.schema
                            ~description:
                              "The active knowledge base's id, as the registry \
                               keeps it under `activeKey`, or null when none \
                               is active."
                            ~type_:[ String; Null ] ~min_length:1 () );
                      ]
                    ~required:
                      [
                        "why";
                        "registered";
                        "active";
                        "activates";
                        "refused";
                        "activeAfter";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "forgets",
             Author.schema
               ~description:
                 "What signing out of a knowledge base, and removing one, \
                  does, by whether the registry holds an entry of it and \
                  whether a sign-in is stored for it."
               ~type_:[ Array ]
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
                        ( "by",
                          Author.schema
                            ~description:
                              "The way it is forgotten: `signOut`, the \
                               registry signing out of it; `removal`, the \
                               registry removing it."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "signOut";
                                String_literal "removal";
                              ]
                            () );
                        ( "registered",
                          Author.schema
                            ~description:
                              "The ids of the knowledge bases the registry \
                               holds, in its order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "stored",
                          Author.schema
                            ~description:
                              "The ids a sign-in is stored for, each under \
                               `sessionKeyPrefix` and the id, in name order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "active",
                          Author.schema
                            ~description:
                              "The active knowledge base's id, as the registry \
                               keeps it under `activeKey`, or null when none \
                               is active."
                            ~type_:[ String; Null ] ~min_length:1 () );
                        ( "forgets",
                          Author.schema
                            ~description:
                              "A knowledge base's id, as the registry keeps it."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "refused",
                          Author.schema
                            ~description:
                              "Whether it is refused, with the SDK's own \
                               error, which names the id."
                            ~type_:[ Boolean ] () );
                        ( "registeredAfter",
                          Author.schema
                            ~description:
                              "The ids of the knowledge bases the registry \
                               holds after, in its order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "storedAfter",
                          Author.schema
                            ~description:
                              "The ids a sign-in is stored for after, in name \
                               order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "activeAfter",
                          Author.schema
                            ~description:
                              "The active knowledge base's id, as the registry \
                               keeps it under `activeKey`, or null when none \
                               is active."
                            ~type_:[ String; Null ] ~min_length:1 () );
                      ]
                    ~required:
                      [
                        "why";
                        "by";
                        "registered";
                        "stored";
                        "active";
                        "forgets";
                        "refused";
                        "registeredAfter";
                        "storedAfter";
                        "activeAfter";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "writtenElsewhere",
             Author.schema
               ~description:
                 "What a registry holds once another context has written the \
                  knowledge bases, their sign-ins or the active one."
               ~type_:[ Array ]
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
                        ( "registered",
                          Author.schema
                            ~description:
                              "The ids of the knowledge bases storage holds \
                               before, in its order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "stored",
                          Author.schema
                            ~description:
                              "The ids a sign-in is stored for before, each \
                               under `sessionKeyPrefix` and the id, in name \
                               order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "active",
                          Author.schema
                            ~description:
                              "The id kept under `activeKey` before, the one \
                               the registry is made active with, or null when \
                               none is active."
                            ~type_:[ String; Null ] ~min_length:1 () );
                        ( "registeredThen",
                          Author.schema
                            ~description:
                              "The ids of the knowledge bases another context \
                               leaves in storage, in its order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "storedThen",
                          Author.schema
                            ~description:
                              "The ids another context leaves a sign-in stored \
                               for, in name order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "activeThen",
                          Author.schema
                            ~description:
                              "The id another context leaves under \
                               `activeKey`, or null when it leaves none there."
                            ~type_:[ String; Null ] ~min_length:1 () );
                        ( "rewritten",
                          Author.schema
                            ~description:
                              "The ids among `storedThen` whose sign-in \
                               another context writes anew, in name order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "registeredAfter",
                          Author.schema
                            ~description:
                              "The ids of the knowledge bases the registry \
                               holds after, in its order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A knowledge base's id, as the registry \
                                    keeps it."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "activeAfter",
                          Author.schema
                            ~description:
                              "The id of the knowledge base the registry holds \
                               active after, or null when none is."
                            ~type_:[ String; Null ] ~min_length:1 () );
                        ( "sessionAfter",
                          Author.schema
                            ~description:
                              "Whether the registry holds a session of the \
                               knowledge base it holds active after."
                            ~type_:[ Boolean ] () );
                      ]
                    ~required:
                      [
                        "why";
                        "registered";
                        "stored";
                        "active";
                        "registeredThen";
                        "storedThen";
                        "activeThen";
                        "rewritten";
                        "registeredAfter";
                        "activeAfter";
                        "sessionAfter";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "openWrittenElsewhere",
             Author.schema
               ~description:
                 "What a registry shows open in a knowledge base once another \
                  context has written what is open."
               ~type_:[ Array ]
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
                        ( "open",
                          Author.schema
                            ~description:
                              "The resources open in kb-a before, each as \
                               definitions/tables/session/stored.ml's \
                               `openResource` keeps it."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Open_resource.v)
                                 ())
                            () );
                        ( "written",
                          Author.schema
                            ~description:
                              "The text another context writes under the key, \
                               or null when it deletes the key."
                            ~type_:[ String; Null ] () );
                        ( "shown",
                          Author.schema
                            ~description:
                              "The ids of the resources the registry shows \
                               open in kb-a after, in the order it shows them."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~ref_:(Author.ref Resource_id.v) ())
                            () );
                      ]
                    ~required:[ "why"; "open"; "written"; "shown" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "viewedWrittenElsewhere",
             Author.schema
               ~description:
                 "What a registry holds as last viewed in a knowledge base \
                  once another context has written where the person was."
               ~type_:[ Array ]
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
                        ( "viewed",
                          Author.schema
                            ~description:
                              "The resource last viewed in kb-a before, or \
                               null for none."
                            ~any_of:
                              [
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "written",
                          Author.schema
                            ~description:
                              "The text another context writes under the key, \
                               or null when it deletes the key."
                            ~type_:[ String; Null ] () );
                        ( "viewedAfter",
                          Author.schema
                            ~description:
                              "The resource the registry holds as last viewed \
                               in kb-a after, or null for none."
                            ~any_of:
                              [
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "viewed"; "written"; "viewedAfter" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [
           "cases";
           "openResourceOrder";
           "activations";
           "forgets";
           "writtenElsewhere";
           "openWrittenElsewhere";
           "viewedWrittenElsewhere";
         ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
