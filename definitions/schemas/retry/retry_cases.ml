open Xynolog_protocol_schema

let v =
  Author.table_schema "retry" "cases"
    (Author.schema
       ~description:
         "definitions/tables/retry/cases.ml: whether a failed request is worth \
          another attempt, by each of the five rules, and the wait a \
          `Retry-After` header states."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "rules",
             Author.schema
               ~description:"What each rule answers, told apart by `rule`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema
                          ~description:
                            "A boot pass or a bus request, asked about a \
                             response's status."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "rule",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "boot" ] () );
                              ( "status",
                                Author.schema ~ref_:(Author.ref Http_status.v)
                                  () );
                              ("retries", Author.schema ~type_:[ Boolean ] ());
                            ]
                          ~required:[ "why"; "rule"; "status"; "retries" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:
                            "A job's retry budget, asked about a response's \
                             status."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "rule",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "job" ] () );
                              ( "status",
                                Author.schema ~ref_:(Author.ref Http_status.v)
                                  () );
                              ("retries", Author.schema ~type_:[ Boolean ] ());
                            ]
                          ~required:[ "why"; "rule"; "status"; "retries" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:
                            "An HTTP client's request, asked about a \
                             response's status, the request's method, and \
                             whether it carries an `Idempotency-Key`. A status \
                             or method left out is unstated."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "rule",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "transport" ]
                                  () );
                              ( "status",
                                Author.schema ~ref_:(Author.ref Http_status.v)
                                  () );
                              ( "method",
                                Author.schema
                                  ~description:
                                    "The request's method, read in any case."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "keyed",
                                Author.schema
                                  ~description:
                                    "Whether the request carries an \
                                     `Idempotency-Key`. Left out, it carries \
                                     none."
                                  ~type_:[ Boolean ] () );
                              ("retries", Author.schema ~type_:[ Boolean ] ());
                            ]
                          ~required:[ "why"; "rule"; "retries" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:
                            "Exchanging a refresh token at its issuer, asked \
                             about the issuer's answer. A status left out is \
                             no response at all."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "rule",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "refresh" ]
                                  () );
                              ( "status",
                                Author.schema ~ref_:(Author.ref Http_status.v)
                                  () );
                              ("retries", Author.schema ~type_:[ Boolean ] ());
                            ]
                          ~required:[ "why"; "rule"; "retries" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:
                            "A request its sender sends again itself, asked \
                             about the code it failed with: a job's follower's \
                             ask for the job's status, and a held job's \
                             commit."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "rule",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "follow" ]
                                  () );
                              ( "code",
                                Author.schema
                                  ~ref_:(Author.ref Request_failure_code.v)
                                  () );
                              ("retries", Author.schema ~type_:[ Boolean ] ());
                            ]
                          ~required:[ "why"; "rule"; "code"; "retries" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
           ( "retryAfter",
             Author.schema
               ~description:"The wait a `Retry-After` header states."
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
                        ( "header",
                          Author.schema
                            ~description:
                              "The header's value as received, or null when \
                               the response has none."
                            ~type_:[ String; Null ] () );
                        ( "ms",
                          Author.schema
                            ~description:
                              "The wait it states, in milliseconds, or null \
                               when it states none."
                            ~type_:[ Integer; Null ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                      ]
                    ~required:[ "why"; "header"; "ms" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "rules"; "retryAfter" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
