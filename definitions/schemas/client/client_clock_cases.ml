open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "clock-cases"
    (Author.schema
       ~description:
         "definitions/tables/client/clock_cases.ml: every wait a Xynolog \
          client makes, each one's end stated on a clock its caller moves."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~description:"The cases." ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "subject",
                          Author.schema
                            ~description:
                              "What the runner builds and what it counts."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "degradedStream";
                                String_literal "deviceGrant";
                                String_literal "discovery";
                                String_literal "handoffLinger";
                                String_literal "heldJobStall";
                                String_literal "invalidationWindow";
                                String_literal "jobFollower";
                                String_literal "jobPoll";
                                String_literal "jobPollTimeout";
                                String_literal "refusedAccountToken";
                                String_literal "refusedAgentGrant";
                                String_literal "refusedAgentSignIn";
                                String_literal "refusedBusRequest";
                                String_literal "refusedStream";
                                String_literal "renewal";
                                String_literal "saveDebounce";
                                String_literal "scopeLetGo";
                                String_literal "scopeTaken";
                                String_literal "sharedAccountToken";
                                String_literal "timedOutBusRequest";
                                String_literal "unansweredEmit";
                                String_literal "unansweredRequest";
                                String_literal "unansweredStream";
                                String_literal "unreachableAgentSignIn";
                              ]
                            () );
                        ( "case",
                          Author.schema ~description:"What the case is."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "steps",
                          Author.schema ~description:"The steps, run in order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema
                                       ~description:
                                         "`settle` lets what is ready run, \
                                          moving no time; `act` does the \
                                          subject's action, then settles."
                                       ~type_:[ String ]
                                       ~enum:
                                         [
                                           String_literal "settle";
                                           String_literal "act";
                                         ]
                                       ();
                                     Author.schema ~title:"Counted"
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "counted",
                                             Author.schema
                                               ~description:
                                                 "How many times what the \
                                                  subject counts has happened \
                                                  since the case began."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                         ]
                                       ~required:[ "counted" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Pass"
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "pass",
                                             Author.schema
                                               ~one_of:
                                                 [
                                                   Author.schema
                                                     ~description:
                                                       "A duration in \
                                                        milliseconds."
                                                     ~type_:[ Integer ]
                                                     ~minimum:1.
                                                     ~maximum:9007199254740991.
                                                     ();
                                                   Author.schema
                                                     ~description:
                                                       "A duration named by a \
                                                        timing."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "timing",
                                                           Author.schema
                                                             ~description:
                                                               "A name of \
                                                                definitions/tables/client/timing.ml, \
                                                                or a retry \
                                                                budget's name, \
                                                                a dot and one \
                                                                of its \
                                                                members."
                                                             ~type_:[ String ]
                                                             ~pattern:
                                                               "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)?$"
                                                             () );
                                                         ( "times",
                                                           Author.schema
                                                             ~description:
                                                               "What the \
                                                                timing is \
                                                                scaled by."
                                                             ~type_:[ Number ]
                                                             () );
                                                         ( "plusMs",
                                                           Author.schema
                                                             ~description:
                                                               "The \
                                                                milliseconds \
                                                                the scaled \
                                                                timing is \
                                                                moved by."
                                                             ~type_:[ Integer ]
                                                             ~minimum:
                                                               (-9007199254740991.)
                                                             ~maximum:
                                                               9007199254740991.
                                                             () );
                                                       ]
                                                     ~required:[ "timing" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                 ]
                                               () );
                                         ]
                                       ~required:[ "pass" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            ~min_items:1 () );
                        ( "given",
                          Author.schema
                            ~description:"What the subject leaves open."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "retryAfterSeconds",
                                  Author.schema
                                    ~description:
                                      "The `Retry-After` a refusal carries, in \
                                       seconds."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "lifetimeSeconds",
                                  Author.schema
                                    ~description:
                                      "How long an issued access token lives, \
                                       in seconds."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "intervalSeconds",
                                  Author.schema
                                    ~description:
                                      "The `interval` the device authorization \
                                       answers with, in seconds."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "answers",
                                  Author.schema
                                    ~description:
                                      "What the token endpoint answers each \
                                       ask with, the last repeating."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~description:"An OAuth error code."
                                         ~type_:[ String ]
                                         ~pattern:"^[a-z]+(_[a-z]+)*$" ())
                                    ~min_items:1 () );
                                ( "status",
                                  Author.schema
                                    ~description:
                                      "The status the server a subject names \
                                       answers with."
                                    ~type_:[ Integer ] ~minimum:1e+02
                                    ~maximum:599. () );
                              ]
                            ~required:[]
                            ~additional_properties:(Boolean_schema false)
                            ~min_properties:1 () );
                      ]
                    ~required:[ "subject"; "case"; "steps" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
