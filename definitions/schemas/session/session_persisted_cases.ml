open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "persisted-cases"
    (Author.schema
       ~description:
         "definitions/tables/session/persisted_cases.ml: what a client keeps \
          of one person in a SessionStorage, and when it is read, written and \
          deleted."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "people",
             Author.schema ~description:"The people the parts name, by name."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("did", Author.schema ~ref_:(Author.ref User_id.v) ());
                        ( "personKey",
                          Author.schema
                            ~description:
                              "The key the did makes: the unpadded base64url \
                               SHA-256 of its UTF-8."
                            ~type_:[ String ] ~pattern:"^[A-Za-z0-9_-]{43}$" ()
                        );
                      ]
                    ~required:[ "did"; "personKey" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "keys",
             Author.schema
               ~description:"The keys a knowledge base and a person make."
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
                        ( "kbId",
                          Author.schema ~description:"The knowledge base's id."
                            ~type_:[ String ] ~min_length:1 () );
                        ("did", Author.schema ~ref_:(Author.ref User_id.v) ());
                        ( "personKey",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/people/additionalProperties/properties/personKey")
                            () );
                        ( "lastEventIdKey",
                          Author.schema
                            ~description:"The key of the stream's places."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "cacheKeys",
                          Author.schema
                            ~description:
                              "The key of each persisted query, by its name, \
                               in the order \
                               definitions/tables/client/refresh.ml lists \
                               them."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            () );
                      ]
                    ~required:
                      [
                        "why";
                        "kbId";
                        "did";
                        "personKey";
                        "lastEventIdKey";
                        "cacheKeys";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "forgetStorage",
             Author.schema
               ~description:
                 "What storage holds: each key, and the text kept under it."
               ~type_:[ Object ]
               ~additional_properties:(Author.schema ~type_:[ String ] ())
               () );
           ( "forget",
             Author.schema
               ~description:"What forgetting kb-a's stored sign-in deletes."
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
                              "The way kb-a's stored sign-in is forgotten."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "signOut";
                                String_literal "removal";
                                String_literal "signIn";
                                String_literal "expiry";
                                String_literal "refusal";
                              ]
                            () );
                        ( "stored",
                          Author.schema
                            ~description:
                              "The token the session found, for `expiry` and \
                               `refusal`. Absent for any other way."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "expired";
                                String_literal "unexpired";
                              ]
                            () );
                        ( "signedIn",
                          Author.schema
                            ~description:
                              "What kb-a's stored sign-in is: one whose \
                               personKey is jo's, one with none, or nothing \
                               stored."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "named";
                                String_literal "unnamed";
                                String_literal "none";
                              ]
                            () );
                        ( "open",
                          Author.schema
                            ~description:
                              "Whether kb-a is active when its sign-in is \
                               forgotten."
                            ~type_:[ Boolean ] () );
                        ( "removes",
                          Author.schema
                            ~description:
                              "What forgetting deletes: every key of the \
                               person the sign-in named on kb-a, or none."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "person";
                                String_literal "nothing";
                              ]
                            () );
                      ]
                    ~required:[ "why"; "by"; "signedIn"; "open"; "removes" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ("whoAmI", Author.schema ~ref_:(Author.ref User_response.v) ());
           ( "startupStorage",
             Author.schema
               ~description:
                 "What storage holds: each key, and the text kept under it."
               ~type_:[ Object ]
               ~additional_properties:(Author.schema ~type_:[ String ] ())
               () );
           ( "startup",
             Author.schema
               ~description:"A session of kb-a made over `startupStorage`."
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
                        ( "signedIn",
                          Author.schema
                            ~description:
                              "What kb-a's stored sign-in is: one whose \
                               personKey is jo's, one with none, or nothing \
                               stored."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "named";
                                String_literal "unnamed";
                                String_literal "none";
                              ]
                            () );
                        ( "gateway",
                          Author.schema
                            ~description:
                              "How the gateway answers who the token is: jo, \
                               with `whoAmI`, or not at all."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "names";
                                String_literal "unreachable";
                              ]
                            () );
                        ( "first",
                          Author.schema
                            ~description:
                              "What the client gives for res-2 before the \
                               gateway has answered."
                            ~type_:[ String ]
                            ~enum:
                              [ String_literal "kept"; String_literal "fresh" ]
                            () );
                        ( "then",
                          Author.schema
                            ~description:
                              "What the client gives for res-1 after."
                            ~type_:[ String ]
                            ~enum:
                              [ String_literal "kept"; String_literal "fresh" ]
                            () );
                        ( "recorded",
                          Author.schema
                            ~description:
                              "The personKey the stored sign-in holds once the \
                               gateway has answered, or null for none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/people/additionalProperties/properties/personKey")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "place",
                          Author.schema
                            ~description:
                              "The event id the stream resumes res-1's scope \
                               from, or null for none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Persisted_event_id.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "untouched",
                          Author.schema
                            ~description:
                              "Whether, once the client has closed, storage \
                               holds what `startupStorage` held and nothing \
                               else under either prefix. Absent where the row \
                               does not state it."
                            ~type_:[ Boolean ] () );
                      ]
                    ~required:
                      [
                        "why";
                        "signedIn";
                        "gateway";
                        "first";
                        "then";
                        "recorded";
                        "place";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "crossTab",
             Author.schema
               ~description:"Another context writing kb-a's stored sign-in."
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
                        ( "stored",
                          Author.schema
                            ~description:
                              "The sign-in kept in the stored one's place, by \
                               the personKey it holds; null when it is \
                               forgotten."
                            ~type_:[ Object; Null ]
                            ~properties:
                              [
                                ( "personKey",
                                  Author.schema
                                    ~description:
                                      "The personKey the sign-in holds, or \
                                       null for none."
                                    ~any_of:
                                      [
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/people/additionalProperties/properties/personKey")
                                          ();
                                        Author.schema ~type_:[ Null ] ();
                                      ]
                                    () );
                              ]
                            ~required:[ "personKey" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "saved",
                          Author.schema
                            ~description:
                              "Whether jo's `resource` key then holds the \
                               value the client held."
                            ~type_:[ Boolean ] () );
                      ]
                    ~required:[ "why"; "stored"; "saved" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "inProcess",
             Author.schema
               ~description:
                 "This process changing the session's sign-in through what \
                  holds it."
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
                        ( "stored",
                          Author.schema
                            ~description:
                              "The sign-in kept in the stored one's place, by \
                               the personKey it holds; null when it is \
                               forgotten."
                            ~type_:[ Object; Null ]
                            ~properties:
                              [
                                ( "personKey",
                                  Author.schema
                                    ~description:
                                      "The personKey the sign-in holds, or \
                                       null for none."
                                    ~any_of:
                                      [
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/people/additionalProperties/properties/personKey")
                                          ();
                                        Author.schema ~type_:[ Null ] ();
                                      ]
                                    () );
                              ]
                            ~required:[ "personKey" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "saved",
                          Author.schema
                            ~description:
                              "Whether jo's `resource` key then holds the \
                               value the client held."
                            ~type_:[ Boolean ] () );
                      ]
                    ~required:[ "why"; "stored"; "saved" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "resumeFrom",
             Author.schema ~description:"Where the stream resumes from."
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
                        ( "frames",
                          Author.schema
                            ~description:
                              "The ids of the events the stream delivers on \
                               res-1's scope, in order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            ~min_items:1 () );
                        ( "resumes",
                          Author.schema
                            ~description:
                              "The event id the stream resumes res-1's scope \
                               from, or null for none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Persisted_event_id.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "frames"; "resumes" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [
           "people";
           "keys";
           "forgetStorage";
           "forget";
           "whoAmI";
           "startupStorage";
           "startup";
           "crossTab";
           "inProcess";
           "resumeFrom";
         ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
