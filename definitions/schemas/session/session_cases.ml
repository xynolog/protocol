open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "cases"
    (Author.schema
       ~description:
         "definitions/tables/session/cases.ml: how a client holds a session: \
          when it renews its token, what it reads of one, and what it does at \
          its start and when the gateway refuses its token."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "told",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~comment:
                 "The reasons a session ends with, each SDK's \
                  `SessionEndReason`: a JSON Schema of a string, JSON, as it \
                  is given."
               () );
           ( "refreshSchedule",
             Author.schema
               ~description:"How long to wait before renewing a token."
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
                        ( "claims",
                          Author.schema
                            ~description:
                              "The token's claims, which a runner puts in any \
                               JWT. Absent when the row gives a `token`."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "iat",
                                  Author.schema
                                    ~description:
                                      "When the token was issued, in seconds."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "exp",
                                  Author.schema
                                    ~description:"When it expires, in seconds."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                              ]
                            ~required:[]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "token",
                          Author.schema
                            ~description:
                              "A literal token. Absent when the row gives \
                               `claims`."
                            ~type_:[ String ] () );
                        ( "now",
                          Author.schema ~description:"The time, in seconds."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "delay",
                          Author.schema
                            ~description:
                              "How long to wait before renewing, in seconds; \
                               null for no renewal."
                            ~type_:[ Integer; Null ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                      ]
                    ~required:[ "why"; "now"; "delay" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "tokenExpiry",
             Author.schema ~description:"Reading `exp` out of a token."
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
                        ( "token",
                          Author.schema ~description:"The token."
                            ~type_:[ String ] () );
                        ( "exp",
                          Author.schema
                            ~description:
                              "Its `exp`, or null when none can be read."
                            ~type_:[ Integer; Null ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                      ]
                    ~required:[ "why"; "token"; "exp" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "startup",
             Author.schema
               ~description:
                 "What a session does with the credential it finds stored."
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
                            ~description:"The access token found stored."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "unexpired";
                                String_literal "expired";
                                String_literal "none";
                              ]
                            () );
                        ( "gateway",
                          Author.schema
                            ~description:
                              "What the gateway answers each time it is asked; \
                               the last repeats."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~enum:
                                   [
                                     String_literal "accepts";
                                     String_literal "refuses";
                                     String_literal "unreachable";
                                   ]
                                 ())
                            ~min_items:1 () );
                        ( "issuer",
                          Author.schema
                            ~description:
                              "What the issuer answers each renewal; the last \
                               repeats."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~enum:
                                   [
                                     String_literal "renews";
                                     String_literal "refuses";
                                     String_literal "unreachable";
                                   ]
                                 ())
                            ~min_items:1 () );
                        ( "asks",
                          Author.schema
                            ~description:"How many times the gateway is asked."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "renewals",
                          Author.schema
                            ~description:
                              "How many times the issuer is asked to renew."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "ends",
                          Author.schema ~description:"How the session ends."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "signed-in";
                                String_literal "signed-out";
                                String_literal "unconfirmed";
                              ]
                            () );
                        ( "told",
                          Author.schema
                            ~description:
                              "The reason the session gives `onAuthFailed`, \
                               one of the table's `told`; null for none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Session_end_reason.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "error",
                          Author.schema
                            ~description:
                              "The code the session reports, of \
                               definitions/tables/errors/codes.ml's `session`; \
                               null for none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Errors_codes.v
                                       "/properties/job/properties/codes/items/properties/code")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "kept",
                          Author.schema
                            ~description:"Whether a session is still stored."
                            ~type_:[ Boolean ] () );
                        ( "then",
                          Author.schema
                            ~description:
                              "What a session that ends signed out and kept \
                               what is stored comes to once it has renewed \
                               once more on its own. Absent for any other."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "asks",
                                  Author.schema ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "renewals",
                                  Author.schema ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "ends",
                                  Author.schema
                                    ~description:"How the session ends."
                                    ~type_:[ String ]
                                    ~enum:
                                      [
                                        String_literal "signed-in";
                                        String_literal "signed-out";
                                        String_literal "unconfirmed";
                                      ]
                                    () );
                              ]
                            ~required:[ "asks"; "renewals"; "ends" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:
                      [
                        "why";
                        "stored";
                        "gateway";
                        "issuer";
                        "asks";
                        "renewals";
                        "ends";
                        "told";
                        "error";
                        "kept";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "refusal",
             Author.schema
               ~description:
                 "What a running session does when the gateway refuses a token."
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
                        ( "refused",
                          Author.schema
                            ~description:"Which token the gateway refused."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "held"; String_literal "replaced";
                              ]
                            () );
                        ( "issuer",
                          Author.schema
                            ~description:
                              "What the issuer answers each renewal; the last \
                               repeats."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~enum:
                                   [
                                     String_literal "renews";
                                     String_literal "refuses";
                                     String_literal "unreachable";
                                   ]
                                 ())
                            ~min_items:1 () );
                        ( "gateway",
                          Author.schema
                            ~description:
                              "What the gateway answers each time it is asked; \
                               the last repeats."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~enum:
                                   [
                                     String_literal "accepts";
                                     String_literal "refuses";
                                     String_literal "unreachable";
                                   ]
                                 ())
                            ~min_items:1 () );
                        ( "asks",
                          Author.schema
                            ~description:
                              "How many times the gateway is asked, from the \
                               refusal on."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "renewals",
                          Author.schema
                            ~description:
                              "How many times the issuer is asked to renew, \
                               from the refusal on."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "given",
                          Author.schema
                            ~description:"Whether `refresh` gives a token."
                            ~type_:[ Boolean ] () );
                        ( "ends",
                          Author.schema ~description:"How the session ends."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "signed-in";
                                String_literal "signed-out";
                                String_literal "unconfirmed";
                              ]
                            () );
                        ( "told",
                          Author.schema
                            ~description:
                              "The reason the session gives `onAuthFailed`, \
                               one of the table's `told`; null for none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Session_end_reason.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "error",
                          Author.schema
                            ~description:
                              "The code the session reports, of \
                               definitions/tables/errors/codes.ml's `session`; \
                               null for none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Errors_codes.v
                                       "/properties/job/properties/codes/items/properties/code")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "kept",
                          Author.schema
                            ~description:"Whether a session is still stored."
                            ~type_:[ Boolean ] () );
                        ( "then",
                          Author.schema
                            ~description:
                              "What a session that ends signed out and kept \
                               what is stored comes to once it has renewed \
                               once more on its own. Absent for any other."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "asks",
                                  Author.schema ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "renewals",
                                  Author.schema ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "ends",
                                  Author.schema
                                    ~description:"How the session ends."
                                    ~type_:[ String ]
                                    ~enum:
                                      [
                                        String_literal "signed-in";
                                        String_literal "signed-out";
                                        String_literal "unconfirmed";
                                      ]
                                    () );
                              ]
                            ~required:[ "asks"; "renewals"; "ends" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:
                      [
                        "why";
                        "refused";
                        "issuer";
                        "gateway";
                        "asks";
                        "renewals";
                        "given";
                        "ends";
                        "told";
                        "error";
                        "kept";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [ "told"; "refreshSchedule"; "tokenExpiry"; "startup"; "refusal" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
