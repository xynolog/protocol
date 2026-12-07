open Xynolog_protocol_schema

let v =
  Author.table_schema "errors" "codes"
    (Author.schema
       ~description:
         "definitions/tables/errors/codes.ml: the error codes a Xynolog client \
          reports, in one vocabulary for each kind of failure."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "busRequest",
             Author.schema ~description:"Why a bus request did not resolve."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema
                       ~ref_:(Author.local "/properties/job/properties/docs")
                       () );
                   ( "unrecognizedFailure",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/job/properties/codes/items/properties/code")
                       () );
                   ( "codes",
                     Author.schema
                       ~description:
                         "Each code, and the wire's `CommandError.code` it \
                          restates, where it restates one."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "code",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/job/properties/codes/items/properties/code")
                                    () );
                                ( "docs",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/job/properties/docs")
                                    () );
                                ( "wire",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Command_error.v
                                         "/properties/code")
                                    () );
                              ]
                            ~required:[ "code"; "docs" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                 ]
               ~required:[ "docs"; "unrecognizedFailure"; "codes" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "transport",
             Author.schema
               ~description:"The transport-neutral failure vocabulary."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema
                       ~ref_:(Author.local "/properties/job/properties/docs")
                       () );
                   ( "unclassified",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/job/properties/codes/items/properties/code")
                       () );
                   ( "codes",
                     Author.schema
                       ~description:
                         "Each code, and the HTTP statuses it is read from."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~one_of:
                              [
                                Author.schema ~title:"Status"
                                  ~description:
                                    "A code read from one HTTP status."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "code",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/job/properties/codes/items/properties/code")
                                          () );
                                      ( "docs",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/job/properties/docs")
                                          () );
                                      ( "status",
                                        Author.schema
                                          ~ref_:(Author.ref Http_status.v) () );
                                      ( "limitRefusals",
                                        Author.schema
                                          ~description:
                                            "The limit refusals read as this \
                                             code and not as the code of their \
                                             status: each a status and the \
                                             LimitRefusal `code` it carries, \
                                             as a row of \
                                             definitions/tables/gateway/messages.ml \
                                             states them."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "status",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Http_status.v) () );
                                                   ( "code",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Limit_refusal.v
                                                            "/allOf/1/properties/code")
                                                       () );
                                                 ]
                                               ~required:[ "status"; "code" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          ~min_items:1 ~unique_items:true () );
                                    ]
                                  ~required:[ "code"; "docs"; "status" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"StatusFrom"
                                  ~description:
                                    "A code read from every HTTP status at or \
                                     above one."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "code",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/job/properties/codes/items/properties/code")
                                          () );
                                      ( "docs",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/job/properties/docs")
                                          () );
                                      ( "statusFrom",
                                        Author.schema
                                          ~ref_:(Author.ref Http_status.v) () );
                                    ]
                                  ~required:[ "code"; "docs"; "statusFrom" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"NoStatus"
                                  ~description:
                                    "A code no HTTP status is read as."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "code",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/job/properties/codes/items/properties/code")
                                          () );
                                      ( "docs",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/job/properties/docs")
                                          () );
                                    ]
                                  ~required:[ "code"; "docs" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            ())
                       ~min_items:1 () );
                 ]
               ~required:[ "docs"; "unclassified"; "codes" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "job",
             Author.schema
               ~description:
                 "A vocabulary that states nothing of its codes but each one's \
                  docs: here, why a job its client follows ended without a \
                  result."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema
                       ~description:
                         "Its documentation, in prose: what a generated type \
                          or member says of it."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "codes",
                     Author.schema ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "code",
                                  Author.schema
                                    ~description:
                                      "The code, as every SDK names it."
                                    ~type_:[ String ]
                                    ~pattern:"^[a-z]+([.-][a-z]+)*$" () );
                                ( "docs",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/job/properties/docs")
                                    () );
                              ]
                            ~required:[ "code"; "docs" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                 ]
               ~required:[ "docs"; "codes" ]
               ~additional_properties:(Boolean_schema false) () );
           ("session", Author.schema ~ref_:(Author.local "/properties/job") ());
           ("signIn", Author.schema ~ref_:(Author.local "/properties/job") ());
           ( "kbIdentity",
             Author.schema ~ref_:(Author.local "/properties/job") () );
           ( "spanRefusal",
             Author.schema ~ref_:(Author.local "/properties/job") () );
           ( "control",
             Author.schema
               ~description:
                 "Why a request of the launcher's control API failed: each \
                  code, the JSON-RPC code an answer carries it under, and \
                  whether a request that fails with it is retryable."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema
                       ~ref_:(Author.local "/properties/job/properties/docs")
                       () );
                   ( "codes",
                     Author.schema ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "code",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/job/properties/codes/items/properties/code")
                                    () );
                                ( "docs",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/job/properties/docs")
                                    () );
                                ( "rpc",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Control_rpc_codes.v
                                         "/properties/codes/items/properties/number")
                                    ~description:
                                      "The JSON-RPC error's code an answer \
                                       carries it under: a number of \
                                       definitions/tables/control/rpc_codes.ml."
                                    () );
                                ( "retryable",
                                  Author.schema
                                    ~description:
                                      "Whether the same request can succeed \
                                       sent again unchanged, once something \
                                       outside it changes \
                                       (contract/LAUNCHER-CONTROL.md E3): what \
                                       ErrorData's retryable says of it when \
                                       it is answered under its rpc. Under a \
                                       code of \
                                       definitions/tables/control/rpc_codes.ml \
                                       that states its data, the data is that \
                                       row's."
                                    ~type_:[ Boolean ] () );
                              ]
                            ~required:[ "code"; "docs"; "rpc"; "retryable" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                 ]
               ~required:[ "docs"; "codes" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:
         [
           "$comment";
           "busRequest";
           "transport";
           "job";
           "session";
           "signIn";
           "kbIdentity";
           "spanRefusal";
           "control";
         ]
       ~additional_properties:(Boolean_schema false) ())
