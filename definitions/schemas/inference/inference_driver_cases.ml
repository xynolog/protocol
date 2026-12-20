open Xynolog_protocol_schema

let closed ~description ~required properties =
  Author.schema ~description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let text description =
  Author.schema ~description ~type_:[ String ] ~min_length:1 ()

let flag description = Author.schema ~description ~type_:[ Boolean ] ()

let whole ?(least = 0.) description =
  Author.schema ~description ~type_:[ Integer ] ~minimum:least
    ~maximum:9007199254740991. ()

let listed ?(min_items = 0) ~description items =
  Author.schema ~description ~type_:[ Array ] ~items ~min_items ()

let why =
  ( "why",
    Author.schema
      ~ref_:
        (Author.ref_at Case_table.v "/properties/cases/items/properties/why")
      () )

let name =
  ( "name",
    Author.schema
      ~description:"The case's name, unique among the cases of its list."
      ~type_:[ String ] ~pattern:"^[a-z0-9]+(-[a-z0-9]+)*$" () )

let model =
  ( "model",
    text "The model asked: one of `models`, by its name, which is its id." )

(* Stated where a client is not made, and referred to from there. *)
let failure =
  closed ~description:"How a driver fails." ~required:[ "row"; "says" ]
    [
      ( "row",
        Author.schema
          ~description:
            "The row of definitions/tables/worker/messages.ml whose words it \
             fails in: of `factory` where no client is made, and of `errors` \
             otherwise."
          ~type_:[ String ] ~pattern:"^[a-z][a-z-]*[a-z]$" () );
      ("says", text "The whole of its words.");
      ( "raises",
        text
          "Which of the failures a driver declares it is, as \
           definitions/tables/worker/failure_class_cases.ml names them. Absent \
           where it is none of them, and has no class." );
      ( "status",
        whole ~least:400.
          "The status the failure carries. Absent where it carries none." );
      ( "stopReason",
        text
          "Why the model stopped, as the failure carries it. Absent where it \
           carries no such thing." );
    ]

let fails =
  ( "failure",
    Author.schema
      ~ref_:(Author.local "/properties/unmade/items/properties/failure")
      () )

let logged =
  ( "logged",
    listed
      ~description:
        "Each row of `logged` in definitions/tables/worker/messages.ml the \
         driver logs once the answer is in, by its name, in order."
      (Author.schema ~type_:[ String ] ~pattern:"^[a-z][a-z-]*[a-z]$" ()) )

let v =
  Author.table_schema "inference" "driver-cases"
    (Author.schema
       ~description:
         "definitions/tables/inference/driver_cases.ml: what a driver of a \
          provider the model catalogue tells of asks its provider, what it \
          makes of each answer, and when it asks again."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "providers",
             Author.schema
               ~description:
                 "Each provider the model catalogue tells of, by its name \
                  (InferenceProvider), and what is so of every request of it."
               ~type_:[ Object ] ~min_properties:1
               ~property_names:
                 (Author.schema ~ref_:(Author.ref Inference_provider.v) ())
               ~additional_properties:
                 (closed ~description:"How the provider is asked."
                    ~required:
                      [
                        "keyHeader";
                        "keyValue";
                        "atOnce";
                        "checksYield";
                        "connectSeconds";
                      ]
                    [
                      ( "keyHeader",
                        text
                          "The header each request carries the engine's key in."
                      );
                      ( "keyValue",
                        Author.schema
                          ~description:
                            "The header's value: its `{key}` is the key."
                          ~type_:[ String ] ~pattern:"\\{key\\}" () );
                      ( "atOnce",
                        whole ~least:1.
                          "How many generations of one job may be under way at \
                           once (WORKER-SERVICE.md K8)." );
                      ( "checksYield",
                        flag
                          "Whether a linking job on it counts the mentions of \
                           a piece, to check what it found (WORKER-SERVICE.md \
                           K4, K6)." );
                      ( "connectSeconds",
                        whole ~least:1.
                          "How long a connection may take to make. One that \
                           takes longer is one that ended unanswered." );
                      ( "limitsSeconds",
                        whole ~least:1.
                          "How long the request that learns a model's limits \
                           may say nothing. One that says nothing for longer \
                           ended unanswered. Absent where the provider is \
                           asked of no limits." );
                    ])
               () );
           ( "models",
             Author.schema
               ~description:
                 "Each model the cases ask, by its id, with what the model \
                  catalogue says of it. An implementation's test hands its \
                  driver these facts as its own catalogue would state them."
               ~type_:[ Object ] ~min_properties:1
               ~additional_properties:
                 (closed
                    ~description:"What the model catalogue says of a model."
                    ~required:[ "provider"; "contextTokens"; "maxOutputTokens" ]
                    [
                      ( "provider",
                        Author.schema ~ref_:(Author.ref Inference_provider.v) ()
                      );
                      ( "contextTokens",
                        whole ~least:1. "The window the catalogue states." );
                      ( "maxInputTokens",
                        whole ~least:1.
                          "The most input the catalogue says it takes. Absent \
                           where the catalogue states no such number." );
                      ( "maxOutputTokens",
                        whole ~least:1. "The most the catalogue says it writes."
                      );
                      ( "acceptsTemperature",
                        flag
                          "Whether it takes a temperature. Absent where the \
                           catalogue does not say." );
                      ( "holdsToSchema",
                        flag
                          "Whether it holds a reply to a schema. Absent where \
                           the catalogue does not say." );
                      ( "thinkingOff",
                        Author.schema
                          ~description:
                            "Its thinking can be turned off. Absent where the \
                             catalogue names no such way."
                          ~type_:[ Boolean ] ~enum:[ Bool_literal true ] () );
                      ( "efforts",
                        listed ~min_items:1
                          ~description:
                            "The reasoning efforts it takes, by name. Absent \
                             where the catalogue names none."
                          (Author.schema ~type_:[ String ] ~min_length:1 ()) );
                      ( "leastBudget",
                        whole
                          "The fewest tokens of thinking it can be given. \
                           Absent where the catalogue states no such number." );
                    ])
               () );
           ( "unmade",
             listed ~min_items:1
               ~description:
                 "Each model no client can be made for, whatever is asked."
               (closed ~description:"A model no client is made for."
                  ~required:[ "why"; "name"; "model"; "failure" ]
                  [ why; name; model; ("failure", failure) ]) );
           ( "limits",
             listed ~min_items:1
               ~description:
                 "What learning a model's limits asks and makes of the answer."
               (closed ~description:"A model's limits, learned or not."
                  ~required:[ "why"; "name"; "model"; "asked"; "logged" ]
                  [
                    why;
                    name;
                    model;
                    ( "asked",
                      listed
                        ~description:
                          "Each request made, its method and its path from the \
                           engine's `baseUrl`, parted by a space. None has a \
                           body."
                        (Author.schema ~type_:[ String ] ~pattern:"^GET /" ())
                    );
                    ( "status",
                      whole ~least:200.
                        "The status each is answered with. Absent where \
                         nothing is asked, and where the connection of each \
                         ends unanswered." );
                    ( "answer",
                      Author.schema
                        ~comment:
                          "The JSON each is answered with. Absent where \
                           `status` is, and where `answerText` is stated."
                        () );
                    ( "answerText",
                      text "What each is answered with, where it is no JSON." );
                    ( "limits",
                      Author.schema
                        ~ref_:(Author.ref Inference_limits.v)
                        ~description:
                          "The limits learned. Absent where none are."
                        () );
                    fails;
                    logged;
                  ]) );
           ( "requests",
             listed ~min_items:1
               ~description:"What a generation asks its provider."
               (closed ~description:"A generation, and the request it makes."
                  ~required:
                    [
                      "why";
                      "name";
                      "model";
                      "prompt";
                      "maxTokens";
                      "temperature";
                    ]
                  [
                    why;
                    name;
                    model;
                    ("prompt", text "The prompt.");
                    ("maxTokens", whole ~least:1. "The tokens asked for.");
                    ( "temperature",
                      Author.schema
                        ~description:
                          "The temperature the caller asks for, whether or not \
                           it is sent."
                        ~type_:[ Number ] ~minimum:0. () );
                    ( "elements",
                      closed
                        ~description:
                          "What the answer is to be an array of. Absent where \
                           it is to be a text."
                        ~required:[ "service"; "format" ]
                        [
                          ( "service",
                            Author.schema
                              ~description:
                                "The service whose `answer_formats.ml` states \
                                 the element."
                              ~type_:[ String ]
                              ~enum:
                                [
                                  String_literal "worker";
                                  String_literal "librarian";
                                ]
                              () );
                          ("format", text "The element's row there, by name.");
                        ] );
                    ( "path",
                      Author.schema
                        ~description:
                          "The path it is posted to, from the engine's \
                           `baseUrl`. Absent where nothing is asked."
                        ~type_:[ String ] ~pattern:"^/" () );
                    ( "body",
                      Author.schema
                        ~description:
                          "The body, exactly: nothing more, and nothing less. \
                           Absent where nothing is asked."
                        ~type_:[ Object ]
                        ~additional_properties:
                          (Author.schema ~comment:"A member's JSON." ())
                        () );
                    fails;
                  ]) );
           ( "answers",
             listed ~min_items:1
               ~description:"What a driver makes of an answer."
               (closed ~description:"An answer, and what is read of it."
                  ~required:[ "why"; "name"; "model"; "structured"; "logged" ]
                  [
                    why;
                    name;
                    model;
                    ( "structured",
                      flag
                        "Whether an array of the Worker's `highlighting` \
                         element was asked for, and not a text." );
                    ( "status",
                      whole ~least:200.
                        "Its status. Absent where the connection of every \
                         asking ends unanswered." );
                    ( "answer",
                      Author.schema
                        ~comment:
                          "The JSON of its body. Absent where `status` is, and \
                           where `answerText` is stated."
                        () );
                    ("answerText", text "Its body, where that is no JSON.");
                    ( "text",
                      text
                        "The text read. Absent where none was asked for, or \
                         none is read." );
                    ( "elements",
                      listed
                        ~description:
                          "The elements read. Absent where none were asked \
                           for, or none are read."
                        (Author.schema ~type_:[ Object ]
                           ~additional_properties:
                             (Author.schema ~comment:"A member's JSON." ())
                           ()) );
                    ( "stopReason",
                      text
                        "Why the model stopped. Absent where the answer is not \
                         read." );
                    ( "inputTokens",
                      whole
                        "The tokens it is counted as read. Absent where the \
                         provider states none." );
                    ( "outputTokens",
                      whole
                        "The tokens it is counted as written. Absent where the \
                         provider states none." );
                    fails;
                    logged;
                  ]) );
           ( "askings",
             listed ~min_items:1
               ~description:
                 "When a request is asked again, whether it is a generation or \
                  learns limits, of any provider but Ollama, or of the \
                  `provider` a case names."
               (closed ~description:"A request asked until it is done."
                  ~required:[ "why"; "name"; "answers"; "leastWaitsMs" ]
                  [
                    why;
                    name;
                    ( "provider",
                      Author.schema ~ref_:(Author.ref Inference_provider.v) ()
                    );
                    ( "answers",
                      listed ~min_items:1
                        ~description:
                          "What becomes of each asking, in order. There are as \
                           many askings as these, and no more."
                        (closed ~description:"What becomes of one asking."
                           ~required:[]
                           [
                             ( "status",
                               whole ~least:200.
                                 "The status it is answered with. Absent where \
                                  its connection ends unanswered." );
                             ( "headers",
                               Author.schema
                                 ~description:
                                   "The headers of the answer that say when to \
                                    ask again, where `{date}` is the moment \
                                    `dateIn` says, as HTTP writes a date. \
                                    Absent where none does."
                                 ~type_:[ Object ] ~min_properties:1
                                 ~additional_properties:
                                   (Author.schema ~type_:[ String ]
                                      ~min_length:1 ())
                                 () );
                             ( "dateIn",
                               Author.schema
                                 ~description:
                                   "How many seconds after the answer is sent \
                                    the `{date}` of its headers is. A date has \
                                    whole seconds, so it may be read as up to \
                                    a second sooner, and sooner by what the \
                                    answer took to come. Below 0, it has gone \
                                    by. Absent where no header has one."
                                 ~type_:[ Integer ] ~minimum:(-86400.)
                                 ~maximum:86400. () );
                             ( "body",
                               Author.schema
                                 ~description:
                                   "The JSON of its body, where that says when \
                                    to ask again. Absent where it does not."
                                 ~type_:[ Object ]
                                 ~additional_properties:
                                   (Author.schema ~comment:"A member's JSON." ())
                                 () );
                           ]) );
                    ( "leastWaitsMs",
                      listed
                        ~description:
                          "The least wait before each asking after the first, \
                           in milliseconds, in order."
                        (whole "A wait.") );
                    ( "mostWaitsMs",
                      listed
                        ~description:
                          "The most wait before each, in order: a quarter of a \
                           second over a wait the refusal states, for the \
                           driver to ask again, or just short of one it states \
                           where no driver should hear it. Absent where only a \
                           least is stated."
                        (whole "A wait.") );
                    ( "fails",
                      Author.schema
                        ~description:
                          "The row of `errors` in \
                           definitions/tables/worker/messages.ml a generation \
                           asked so fails in, by its name. Absent where the \
                           last asking is answered."
                        ~type_:[ String ] ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                  ]) );
           ( "counted",
             listed ~min_items:1
               ~description:
                 "How a generation is counted (WORKER-SERVICE.md T3), by what \
                  came of it."
               (closed ~description:"What came of a generation."
                  ~required:[ "why"; "name"; "providers"; "structured" ]
                  [
                    why;
                    name;
                    ( "providers",
                      Author.schema
                        ~description:
                          "Each provider a generation can end so with."
                        ~type_:[ Array ]
                        ~items:
                          (Author.schema
                             ~ref_:(Author.ref Inference_provider.v)
                             ())
                        ~min_items:1 ~unique_items:true () );
                    ( "structured",
                      flag
                        "Whether an array of objects was asked for, and not a \
                         text." );
                    ( "fails",
                      Author.schema
                        ~description:
                          "The row of `errors` in \
                           definitions/tables/worker/messages.ml it fails in, \
                           by its name. Absent where its answer is read."
                        ~type_:[ String ] ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                    ( "detail",
                      Author.schema
                        ~description:
                          "The row of `details` there that says why it cannot \
                           be read, by its name, where it fails in \
                           `unreadable`."
                        ~type_:[ String ] ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                    ( "outcome",
                      text
                        "The `inference.outcome` it is counted with. Absent \
                         where nothing was asked of the provider, and nothing \
                         is counted." );
                  ]) );
         ]
       ~required:
         [
           "$comment";
           "providers";
           "models";
           "unmade";
           "limits";
           "requests";
           "answers";
           "askings";
           "counted";
         ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
