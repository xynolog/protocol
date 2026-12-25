open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "state-units"
    (Author.schema
       ~description:
         "definitions/tables/client/state_units.ml: what a client's state \
          units do, case by case, over a scripted transport."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "fixtures",
             Author.schema
               ~description:"The values a case names by `{\"$fixture\": name}`."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "context",
                     Author.schema ~ref_:(Author.ref Gathered_context.v) () );
                   ( "generation",
                     Author.schema
                       ~comment:
                         "A generation's parameters. As the wire writes it, \
                          with the table's special forms (`{\"$has\": …}`, \
                          `{\"code\"}`/`{\"message\"}` and `{\"$fixture\": \
                          name}`): JSON, as it is given."
                       () );
                 ]
               ~required:[ "context"; "generation" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "cases",
             Author.schema ~description:"The cases." ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "unit",
                          Author.schema
                            ~description:
                              "The unit the case is of: a row of \
                               definitions/tables/client/surface.ml's \
                               `stateUnits`."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "case",
                          Author.schema ~description:"What the case is."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "transport",
                          Author.schema
                            ~description:"What answers the client's requests."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "answers",
                                  Author.schema
                                    ~description:
                                      "What answers a request no `replies` \
                                       entry answers."
                                    ~type_:[ String ]
                                    ~enum:
                                      [
                                        String_literal "refuses";
                                        String_literal "never";
                                        String_literal "jobs";
                                      ]
                                    () );
                                ( "replies",
                                  Author.schema
                                    ~description:
                                      "Responses queued by operation, each \
                                       given before `answers`' rule."
                                    ~type_:[ Object ]
                                    ~additional_properties:
                                      (Author.schema ~type_:[ Array ]
                                         ~items:
                                           (Author.schema
                                              ~comment:
                                                "A response. As the wire \
                                                 writes it, with the table's \
                                                 special forms (`{\"$has\": \
                                                 …}`, \
                                                 `{\"code\"}`/`{\"message\"}` \
                                                 and `{\"$fixture\": name}`): \
                                                 JSON, as it is given."
                                              ())
                                         ~min_items:1 ())
                                    ~min_properties:1 () );
                                ( "delayMs",
                                  Author.schema
                                    ~description:
                                      "How long every reply is held, in \
                                       milliseconds."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                              ]
                            ~required:[ "answers" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "made",
                          Author.schema
                            ~description:
                              "Each unit the case builds, by the name its \
                               steps give it, with what it is built from."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "resourceId",
                                       Author.schema
                                         ~ref_:(Author.ref Resource_id.v) () );
                                     ( "locale",
                                       Author.schema
                                         ~description:"A yield unit's locale."
                                         ~type_:[ String ] ~min_length:1 () );
                                     ( "delayMs",
                                       Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/cases/items/properties/steps/items/oneOf/6/properties/pass")
                                         () );
                                     ( "debounceMs",
                                       Author.schema
                                         ~description:
                                           "A search pipeline's debounce, in \
                                            milliseconds."
                                         ~type_:[ Integer ] ~minimum:0.
                                         ~maximum:9007199254740991. () );
                                     ( "initialQuery",
                                       Author.schema
                                         ~description:
                                           "A search pipeline's first query."
                                         ~type_:[ String ] () );
                                   ]
                                 ~required:[]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            ~min_properties:1 () );
                        ( "listen",
                          Author.schema
                            ~description:
                              "The channels of the client's bus read from the \
                               moment the units are made."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.ref_at Bus_frame.v
                                      "/properties/channel")
                                 ())
                            ~min_items:1 () );
                        ( "steps",
                          Author.schema ~description:"The steps, run in order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema ~type_:[ String ]
                                       ~enum:[ String_literal "settle" ]
                                       ();
                                     Author.schema ~title:"Say"
                                       ~description:
                                         "Publishes a frame on the client's \
                                          own bus."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "say",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Bus_frame.v
                                                    "/properties/channel")
                                               () );
                                           ( "correlationId",
                                             Author.schema
                                               ~description:
                                                 "The correlation id the frame \
                                                  carries."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "payload",
                                             Author.schema
                                               ~comment:
                                                 "The frame's payload. As the \
                                                  wire writes it, with the \
                                                  table's special forms \
                                                  (`{\"$has\": …}`, \
                                                  `{\"code\"}`/`{\"message\"}` \
                                                  and `{\"$fixture\": name}`): \
                                                  JSON, as it is given."
                                               () );
                                         ]
                                       ~required:[ "say"; "payload" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Deliver"
                                       ~description:
                                         "Gives the client a frame from the \
                                          wire."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "deliver",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Bus_frame.v
                                                    "/properties/channel")
                                               () );
                                           ( "correlationId",
                                             Author.schema
                                               ~description:
                                                 "The correlation id the frame \
                                                  carries."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "payload",
                                             Author.schema
                                               ~comment:
                                                 "The frame's payload. As the \
                                                  wire writes it, with the \
                                                  table's special forms \
                                                  (`{\"$has\": …}`, \
                                                  `{\"code\"}`/`{\"message\"}` \
                                                  and `{\"$fixture\": name}`): \
                                                  JSON, as it is given."
                                               () );
                                         ]
                                       ~required:[ "deliver"; "payload" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Answer"
                                       ~description:
                                         "Replies to a request the client \
                                          sent, under its correlation id."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "answer",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Bus_frame.v
                                                    "/properties/channel")
                                               () );
                                           ( "nth",
                                             Author.schema
                                               ~description:
                                                 "Which request sent on \
                                                  `answer` is replied to, 0 \
                                                  for the first."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                           ( "reply",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Bus_frame.v
                                                    "/properties/channel")
                                               () );
                                           ( "payload",
                                             Author.schema
                                               ~comment:
                                                 "The reply's payload. As the \
                                                  wire writes it, with the \
                                                  table's special forms \
                                                  (`{\"$has\": …}`, \
                                                  `{\"code\"}`/`{\"message\"}` \
                                                  and `{\"$fixture\": name}`): \
                                                  JSON, as it is given."
                                               () );
                                         ]
                                       ~required:
                                         [ "answer"; "nth"; "reply"; "payload" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"QueueReply"
                                       ~description:
                                         "Queues the next response to an \
                                          operation."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "queueReply",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Bus_frame.v
                                                    "/properties/channel")
                                               () );
                                           ( "response",
                                             Author.schema
                                               ~comment:
                                                 "The response. As the wire \
                                                  writes it, with the table's \
                                                  special forms (`{\"$has\": \
                                                  …}`, \
                                                  `{\"code\"}`/`{\"message\"}` \
                                                  and `{\"$fixture\": name}`): \
                                                  JSON, as it is given."
                                               () );
                                         ]
                                       ~required:[ "queueReply"; "response" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Invoke"
                                       ~description:"Calls a method of a unit."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "invoke",
                                             Author.schema
                                               ~description:"The method's name."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "of",
                                             Author.schema
                                               ~description:
                                                 "The unit, by its name in \
                                                  `made`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "args",
                                             Author.schema
                                               ~description:
                                                 "The method's arguments, by \
                                                  its parameters' names."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~comment:
                                                      "An argument. As the \
                                                       wire writes it, with \
                                                       the table's special \
                                                       forms (`{\"$has\": …}`, \
                                                       `{\"code\"}`/`{\"message\"}` \
                                                       and `{\"$fixture\": \
                                                       name}`): JSON, as it is \
                                                       given."
                                                    ())
                                               () );
                                         ]
                                       ~required:[ "invoke"; "of"; "args" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Pass"
                                       ~description:
                                         "Settles, then moves the clock."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "pass",
                                             Author.schema
                                               ~description:
                                                 "A duration: milliseconds, or \
                                                  a duration of \
                                                  definitions/tables/client/timing.ml \
                                                  scaled and moved."
                                               ~one_of:
                                                 [
                                                   Author.schema
                                                     ~description:
                                                       "Milliseconds."
                                                     ~type_:[ Integer ]
                                                     ~minimum:1.
                                                     ~maximum:9007199254740991.
                                                     ();
                                                   Author.schema
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "timing",
                                                           Author.schema
                                                             ~description:
                                                               "A name of \
                                                                definitions/tables/client/timing.ml's \
                                                                `timing`."
                                                             ~type_:[ String ]
                                                             ~min_length:1 () );
                                                         ( "times",
                                                           Author.schema
                                                             ~description:
                                                               "What the \
                                                                duration is \
                                                                multiplied by."
                                                             ~type_:[ Number ]
                                                             () );
                                                         ( "plusMs",
                                                           Author.schema
                                                             ~description:
                                                               "The \
                                                                milliseconds \
                                                                added to it, \
                                                                after `times`."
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
                                     Author.schema ~title:"Dispose"
                                       ~description:"Disposes a unit."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "dispose",
                                             Author.schema
                                               ~description:
                                                 "The unit, by its name in \
                                                  `made`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                         ]
                                       ~required:[ "dispose" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"AnswerSearch"
                                       ~description:
                                         "Answers a query the case's search \
                                          was asked."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "answerSearch",
                                             Author.schema
                                               ~description:
                                                 "Which query the case's \
                                                  search was asked is \
                                                  answered, 0 for the first."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                           ( "results",
                                             Author.schema
                                               ~description:
                                                 "The answer's results, or \
                                                  null for one still on its \
                                                  way."
                                               ~type_:[ Array; Null ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ String ] ())
                                               () );
                                         ]
                                       ~required:[ "answerSearch"; "results" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Expect"
                                       ~description:
                                         "States what members hold now."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "expect",
                                             Author.schema
                                               ~description:
                                                 "Each unit, by its name in \
                                                  `made`, with what some of \
                                                  its members hold."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~additional_properties:
                                                      (Author.schema
                                                         ~comment:
                                                           "What the member \
                                                            holds. As the wire \
                                                            writes it, with \
                                                            the table's \
                                                            special forms \
                                                            (`{\"$has\": …}`, \
                                                            `{\"code\"}`/`{\"message\"}` \
                                                            and \
                                                            `{\"$fixture\": \
                                                            name}`): JSON, as \
                                                            it is given."
                                                         ())
                                                    ())
                                               ~min_properties:1 () );
                                         ]
                                       ~required:[ "expect" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"SentPayloads"
                                       ~description:
                                         "Lists every request sent on a \
                                          channel so far."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "sent",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Bus_frame.v
                                                    "/properties/channel")
                                               () );
                                           ( "payloads",
                                             Author.schema
                                               ~description:
                                                 "Every request sent on the \
                                                  channel so far, in order."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~comment:
                                                      "A request's payload. As \
                                                       the wire writes it, \
                                                       with the table's \
                                                       special forms \
                                                       (`{\"$has\": …}`, \
                                                       `{\"code\"}`/`{\"message\"}` \
                                                       and `{\"$fixture\": \
                                                       name}`): JSON, as it is \
                                                       given."
                                                    ())
                                               () );
                                         ]
                                       ~required:[ "sent"; "payloads" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"SentCount"
                                       ~description:
                                         "Counts the requests sent on a \
                                          channel so far."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "sent",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Bus_frame.v
                                                    "/properties/channel")
                                               () );
                                           ( "count",
                                             Author.schema
                                               ~description:
                                                 "How many requests were sent \
                                                  on the channel so far."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                         ]
                                       ~required:[ "sent"; "count" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"NothingSent"
                                       ~description:"Says no request was sent."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "nothingSent",
                                             Author.schema ~type_:[ Boolean ]
                                               ~enum:[ Bool_literal true ] () );
                                         ]
                                       ~required:[ "nothingSent" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Heard"
                                       ~description:
                                         "Lists what the listened channels \
                                          carried."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "heard",
                                             Author.schema
                                               ~description:
                                                 "Exactly what the `listen` \
                                                  channels carried since the \
                                                  units were made or since the \
                                                  last `heard`."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "channel",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref_at
                                                                 Bus_frame.v
                                                                 "/properties/channel")
                                                            () );
                                                        ( "correlationId",
                                                          Author.schema
                                                            ~description:
                                                              "The correlation \
                                                               id the frame \
                                                               carries, or the \
                                                               one the `nth` \
                                                               request sent on \
                                                               `sent` carried."
                                                            ~one_of:
                                                              [
                                                                Author.schema
                                                                  ~type_:
                                                                    [ String ]
                                                                  ~min_length:1
                                                                  ();
                                                                Author.schema
                                                                  ~type_:
                                                                    [ Object ]
                                                                  ~properties:
                                                                    [
                                                                      ( "sent",
                                                                        Author
                                                                        .schema
                                                                          ~ref_:
                                                                            (Author
                                                                             .ref_at
                                                                               Bus_frame
                                                                               .v
                                                                               "/properties/channel")
                                                                          () );
                                                                      ( "nth",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "Which \
                                                                             request \
                                                                             sent \
                                                                             on \
                                                                             `sent`, \
                                                                             0 \
                                                                             for \
                                                                             the \
                                                                             first."
                                                                          ~type_:
                                                                            [
                                                                              Integer;
                                                                            ]
                                                                          ~minimum:
                                                                            0.
                                                                          ~maximum:
                                                                            9007199254740991.
                                                                          () );
                                                                    ]
                                                                  ~required:
                                                                    [
                                                                      "sent";
                                                                      "nth";
                                                                    ]
                                                                  ~additional_properties:
                                                                    (Boolean_schema
                                                                       false) ();
                                                              ]
                                                            () );
                                                        ( "payload",
                                                          Author.schema
                                                            ~comment:
                                                              "The frame's \
                                                               payload. As the \
                                                               wire writes it, \
                                                               with the \
                                                               table's special \
                                                               forms \
                                                               (`{\"$has\": \
                                                               …}`, \
                                                               `{\"code\"}`/`{\"message\"}` \
                                                               and \
                                                               `{\"$fixture\": \
                                                               name}`): JSON, \
                                                               as it is given."
                                                            () );
                                                      ]
                                                    ~required:
                                                      [ "channel"; "payload" ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:[ "heard" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Ended"
                                       ~description:
                                         "Names members whose readers have \
                                          ended."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "ended",
                                             Author.schema
                                               ~description:
                                                 "Each unit, by its name in \
                                                  `made`, with members whose \
                                                  readers have ended."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema ~type_:[ Array ]
                                                    ~items:
                                                      (Author.schema
                                                         ~type_:[ String ]
                                                         ~min_length:1 ())
                                                    ~min_items:1 ())
                                               ~min_properties:1 () );
                                         ]
                                       ~required:[ "ended" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"BusDestroyed"
                                       ~description:
                                         "Says whether the client's bus has \
                                          ended."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "busDestroyed",
                                             Author.schema
                                               ~description:
                                                 "Whether the client's bus has \
                                                  ended."
                                               ~type_:[ Boolean ] () );
                                         ]
                                       ~required:[ "busDestroyed" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Searched"
                                       ~description:
                                         "Lists the queries the case's search \
                                          was asked."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "searched",
                                             Author.schema
                                               ~description:
                                                 "Every query the case's \
                                                  search was asked so far, in \
                                                  order."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ String ] ())
                                               () );
                                         ]
                                       ~required:[ "searched" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Reopen"
                                       ~description:
                                         "Drops the client's stream and lets \
                                          it open again."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "reopen",
                                             Author.schema ~type_:[ Boolean ]
                                               ~enum:[ Bool_literal true ] () );
                                         ]
                                       ~required:[ "reopen" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            ~min_items:1 () );
                      ]
                    ~required:[ "unit"; "case"; "transport"; "made"; "steps" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "fixtures"; "cases" ]
       ~additional_properties:(Boolean_schema false) ())
