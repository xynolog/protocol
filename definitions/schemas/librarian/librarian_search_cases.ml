open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "search-cases"
    (Author.schema
       ~description:
         "definitions/tables/librarian/search_cases.ml: what a search of \
          resources by text is given, what each store answers, and the page; \
          and what a lexical page's previews are."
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
                        Author.schema ~title:"Search" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "search",
                                Author.schema ~description:"A search."
                                  ~one_of:
                                    [
                                      Author.schema ~title:"Page"
                                        ~description:
                                          "A search that answers a page."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "filters",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref
                                                     Match_resources_request.v)
                                                () );
                                            ( "semanticFloor",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref_at
                                                     Librarian_config.v
                                                     "/properties/search/properties/semanticFloor")
                                                () );
                                            ( "page",
                                              Author.schema
                                                ~description:"The answer."
                                                ~type_:[ Object ]
                                                ~properties:
                                                  [
                                                    ( "resources",
                                                      Author.schema
                                                        ~description:
                                                          "The resources of \
                                                           the page."
                                                        ~type_:[ Array ]
                                                        ~items:
                                                          (Author.schema
                                                             ~ref_:
                                                               (Author.ref
                                                                  Resource_descriptor
                                                                  .v)
                                                             ())
                                                        () );
                                                    ( "total",
                                                      Author.schema
                                                        ~ref_:
                                                          (Author.ref_at
                                                             Match_resources_response
                                                             .v
                                                             "/properties/total")
                                                        () );
                                                    ( "matchKind",
                                                      Author.schema
                                                        ~ref_:
                                                          (Author.ref_at
                                                             Match_resources_response
                                                             .v
                                                             "/properties/matchKind")
                                                        () );
                                                  ]
                                                ~required:
                                                  [
                                                    "resources";
                                                    "total";
                                                    "matchKind";
                                                  ]
                                                ~additional_properties:
                                                  (Boolean_schema false) () );
                                            ( "graph",
                                              Author.schema
                                                ~description:
                                                  "The graph's listing of \
                                                   resources."
                                                ~one_of:
                                                  [
                                                    Author.schema
                                                      ~title:"Answers"
                                                      ~description:
                                                        "The store answers."
                                                      ~type_:[ Object ]
                                                      ~properties:
                                                        [
                                                          ( "asked",
                                                            Author.schema
                                                              ~description:
                                                                "What the \
                                                                 graph is \
                                                                 asked."
                                                              ~type_:[ Object ]
                                                              ~properties:
                                                                [
                                                                  ( "search",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "The \
                                                                         text, \
                                                                         without \
                                                                         the \
                                                                         spaces \
                                                                         before \
                                                                         and \
                                                                         after \
                                                                         it."
                                                                      ~type_:
                                                                        [
                                                                          String;
                                                                        ] () );
                                                                  ( "offset",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "How \
                                                                         many \
                                                                         matching \
                                                                         resources \
                                                                         are \
                                                                         passed \
                                                                         over."
                                                                      ~type_:
                                                                        [
                                                                          Integer;
                                                                        ]
                                                                      ~minimum:
                                                                        0.
                                                                      ~maximum:
                                                                        9007199254740991.
                                                                      () );
                                                                  ( "limit",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "The \
                                                                         most \
                                                                         resources \
                                                                         the \
                                                                         page \
                                                                         has."
                                                                      ~type_:
                                                                        [
                                                                          Integer;
                                                                        ]
                                                                      ~minimum:
                                                                        1.
                                                                      ~maximum:
                                                                        9007199254740991.
                                                                      () );
                                                                  ( "archived",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "Whether \
                                                                         the \
                                                                         resources \
                                                                         are \
                                                                         archived."
                                                                      ~type_:
                                                                        [
                                                                          Boolean;
                                                                        ] () );
                                                                  ( "entityTypes",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "The \
                                                                         entity \
                                                                         types \
                                                                         the \
                                                                         resources \
                                                                         are \
                                                                         to be \
                                                                         of."
                                                                      ~type_:
                                                                        [
                                                                          Array;
                                                                        ]
                                                                      ~items:
                                                                        (Author
                                                                         .schema
                                                                           ~type_:
                                                                             [
                                                                               String;
                                                                             ]
                                                                           ())
                                                                      () );
                                                                ]
                                                              ~required:
                                                                [
                                                                  "search";
                                                                  "offset";
                                                                  "limit";
                                                                ]
                                                              ~additional_properties:
                                                                (Boolean_schema
                                                                   false) () );
                                                          ( "answers",
                                                            Author.schema
                                                              ~description:
                                                                "One page of \
                                                                 resources, \
                                                                 and the total \
                                                                 of all that \
                                                                 match."
                                                              ~type_:[ Object ]
                                                              ~properties:
                                                                [
                                                                  ( "resources",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "One \
                                                                         page \
                                                                         of \
                                                                         the \
                                                                         resources \
                                                                         that \
                                                                         match."
                                                                      ~type_:
                                                                        [
                                                                          Array;
                                                                        ]
                                                                      ~items:
                                                                        (Author
                                                                         .schema
                                                                           ~ref_:
                                                                             (Author
                                                                              .ref
                                                                                Resource_descriptor
                                                                                .v)
                                                                           ())
                                                                      () );
                                                                  ( "total",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "How \
                                                                         many \
                                                                         resources \
                                                                         match \
                                                                         in \
                                                                         all."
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
                                                                  "resources";
                                                                  "total";
                                                                ]
                                                              ~additional_properties:
                                                                (Boolean_schema
                                                                   false) () );
                                                        ]
                                                      ~required:
                                                        [ "asked"; "answers" ]
                                                      ~additional_properties:
                                                        (Boolean_schema false)
                                                      ();
                                                    Author.schema ~title:"Fails"
                                                      ~description:
                                                        "The store fails."
                                                      ~type_:[ Object ]
                                                      ~properties:
                                                        [
                                                          ( "asked",
                                                            Author.schema
                                                              ~ref_:
                                                                (Author.local
                                                                   "/properties/cases/items/oneOf/0/properties/search/oneOf/0/properties/graph/oneOf/0/properties/asked")
                                                              () );
                                                          ( "fails",
                                                            Author.schema
                                                              ~description:
                                                                "The store \
                                                                 fails."
                                                              ~type_:[ Boolean ]
                                                              ~enum:
                                                                [
                                                                  Bool_literal
                                                                    true;
                                                                ] () );
                                                        ]
                                                      ~required:
                                                        [ "asked"; "fails" ]
                                                      ~additional_properties:
                                                        (Boolean_schema false)
                                                      ();
                                                  ]
                                                () );
                                            ( "embedding",
                                              Author.schema
                                                ~description:
                                                  "The embedding of the text."
                                                ~one_of:
                                                  [
                                                    Author.schema
                                                      ~title:"Answers"
                                                      ~description:
                                                        "The store answers."
                                                      ~type_:[ Object ]
                                                      ~properties:
                                                        [
                                                          ( "asked",
                                                            Author.schema
                                                              ~description:
                                                                "The text \
                                                                 embedded."
                                                              ~type_:[ String ]
                                                              () );
                                                          ( "answers",
                                                            Author.schema
                                                              ~description:
                                                                "The vector."
                                                              ~type_:[ Array ]
                                                              ~items:
                                                                (Author.schema
                                                                   ~type_:
                                                                     [ Number ]
                                                                   ())
                                                              ~min_items:1 () );
                                                        ]
                                                      ~required:
                                                        [ "asked"; "answers" ]
                                                      ~additional_properties:
                                                        (Boolean_schema false)
                                                      ();
                                                    Author.schema ~title:"Fails"
                                                      ~description:
                                                        "The store fails."
                                                      ~type_:[ Object ]
                                                      ~properties:
                                                        [
                                                          ( "asked",
                                                            Author.schema
                                                              ~ref_:
                                                                (Author.local
                                                                   "/properties/cases/items/oneOf/0/properties/search/oneOf/0/properties/embedding/oneOf/0/properties/asked")
                                                              () );
                                                          ( "fails",
                                                            Author.schema
                                                              ~description:
                                                                "The store \
                                                                 fails."
                                                              ~type_:[ Boolean ]
                                                              ~enum:
                                                                [
                                                                  Bool_literal
                                                                    true;
                                                                ] () );
                                                        ]
                                                      ~required:
                                                        [ "asked"; "fails" ]
                                                      ~additional_properties:
                                                        (Boolean_schema false)
                                                      ();
                                                  ]
                                                () );
                                            ( "index",
                                              Author.schema
                                                ~description:
                                                  "The vector index's search \
                                                   of the chunks of resources."
                                                ~one_of:
                                                  [
                                                    Author.schema
                                                      ~title:"Answers"
                                                      ~description:
                                                        "The store answers."
                                                      ~type_:[ Object ]
                                                      ~properties:
                                                        [
                                                          ( "asked",
                                                            Author.schema
                                                              ~description:
                                                                "What the \
                                                                 index is \
                                                                 asked."
                                                              ~type_:[ Object ]
                                                              ~properties:
                                                                [
                                                                  ( "embedding",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "The \
                                                                         vector \
                                                                         searched \
                                                                         by."
                                                                      ~type_:
                                                                        [
                                                                          Array;
                                                                        ]
                                                                      ~items:
                                                                        (Author
                                                                         .schema
                                                                           ~type_:
                                                                             [
                                                                               Number;
                                                                             ]
                                                                           ())
                                                                      ~min_items:
                                                                        1
                                                                      () );
                                                                  ( "limit",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "The \
                                                                         most \
                                                                         hits \
                                                                         answered."
                                                                      ~type_:
                                                                        [
                                                                          Integer;
                                                                        ]
                                                                      ~minimum:
                                                                        1.
                                                                      ~maximum:
                                                                        9007199254740991.
                                                                      () );
                                                                  ( "entityTypes",
                                                                    Author
                                                                    .schema
                                                                      ~description:
                                                                        "The \
                                                                         entity \
                                                                         types \
                                                                         the \
                                                                         chunks' \
                                                                         resources \
                                                                         are \
                                                                         to be \
                                                                         of."
                                                                      ~type_:
                                                                        [
                                                                          Array;
                                                                        ]
                                                                      ~items:
                                                                        (Author
                                                                         .schema
                                                                           ~type_:
                                                                             [
                                                                               String;
                                                                             ]
                                                                           ())
                                                                      () );
                                                                ]
                                                              ~required:
                                                                [
                                                                  "embedding";
                                                                  "limit";
                                                                ]
                                                              ~additional_properties:
                                                                (Boolean_schema
                                                                   false) () );
                                                          ( "answers",
                                                            Author.schema
                                                              ~description:
                                                                "The hits, one \
                                                                 for a chunk."
                                                              ~type_:[ Array ]
                                                              ~items:
                                                                (Author.schema
                                                                   ~type_:
                                                                     [ Object ]
                                                                   ~properties:
                                                                     [
                                                                       ( "id",
                                                                         Author
                                                                         .schema
                                                                           ~description:
                                                                             "The \
                                                                              chunk's \
                                                                              id."
                                                                           ~type_:
                                                                             [
                                                                               String;
                                                                             ]
                                                                           () );
                                                                       ( "resourceId",
                                                                         Author
                                                                         .schema
                                                                           ~ref_:
                                                                             (Author
                                                                              .ref
                                                                                Resource_id
                                                                                .v)
                                                                           () );
                                                                       ( "score",
                                                                         Author
                                                                         .schema
                                                                           ~ref_:
                                                                             (Author
                                                                              .ref_at
                                                                                Vectors_store_cases
                                                                                .v
                                                                                "/properties/cases/items/properties/reads/items/oneOf/0/properties/answers/items/properties/score")
                                                                           () );
                                                                       ( "text",
                                                                         Author
                                                                         .schema
                                                                           ~ref_:
                                                                             (Author
                                                                              .ref_at
                                                                                Vectors_store_cases
                                                                                .v
                                                                                "/properties/cases/items/properties/reads/items/oneOf/0/properties/answers/items/properties/text")
                                                                           () );
                                                                     ]
                                                                   ~required:
                                                                     [
                                                                       "id";
                                                                       "resourceId";
                                                                       "score";
                                                                       "text";
                                                                     ]
                                                                   ~additional_properties:
                                                                     (Boolean_schema
                                                                        false)
                                                                   ())
                                                              () );
                                                        ]
                                                      ~required:
                                                        [ "asked"; "answers" ]
                                                      ~additional_properties:
                                                        (Boolean_schema false)
                                                      ();
                                                    Author.schema ~title:"Fails"
                                                      ~description:
                                                        "The store fails."
                                                      ~type_:[ Object ]
                                                      ~properties:
                                                        [
                                                          ( "asked",
                                                            Author.schema
                                                              ~ref_:
                                                                (Author.local
                                                                   "/properties/cases/items/oneOf/0/properties/search/oneOf/0/properties/index/oneOf/0/properties/asked")
                                                              () );
                                                          ( "fails",
                                                            Author.schema
                                                              ~description:
                                                                "The store \
                                                                 fails."
                                                              ~type_:[ Boolean ]
                                                              ~enum:
                                                                [
                                                                  Bool_literal
                                                                    true;
                                                                ] () );
                                                        ]
                                                      ~required:
                                                        [ "asked"; "fails" ]
                                                      ~additional_properties:
                                                        (Boolean_schema false)
                                                      ();
                                                  ]
                                                () );
                                            ( "hydrated",
                                              Author.schema
                                                ~description:
                                                  "The hits read back as \
                                                   resources, one for each \
                                                   resource read, in the order \
                                                   they are read."
                                                ~type_:[ Array ]
                                                ~items:
                                                  (Author.schema
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "resource",
                                                           Author.schema
                                                             ~ref_:
                                                               (Author.ref
                                                                  Resource_id.v)
                                                             () );
                                                         ( "graph",
                                                           Author.schema
                                                             ~description:
                                                               "What the graph \
                                                                answers for \
                                                                the resource: \
                                                                a description, \
                                                                or null."
                                                             ~one_of:
                                                               [
                                                                 Author.schema
                                                                   ~title:
                                                                     "Answers"
                                                                   ~description:
                                                                     "What the \
                                                                      store \
                                                                      answers."
                                                                   ~type_:
                                                                     [ Object ]
                                                                   ~properties:
                                                                     [
                                                                       ( "answers",
                                                                         Author
                                                                         .schema
                                                                           ~any_of:
                                                                             [
                                                                               Author
                                                                               .schema
                                                                                ~ref_:
                                                                                (
                                                                                Author
                                                                                .ref
                                                                                Resource_descriptor
                                                                                .v)
                                                                                ();
                                                                               Author
                                                                               .schema
                                                                                ~type_:
                                                                                [
                                                                                Null;
                                                                                ]
                                                                                ();
                                                                             ]
                                                                           () );
                                                                     ]
                                                                   ~required:
                                                                     [
                                                                       "answers";
                                                                     ]
                                                                   ~additional_properties:
                                                                     (Boolean_schema
                                                                        false)
                                                                   ();
                                                                 Author.schema
                                                                   ~title:
                                                                     "Fails"
                                                                   ~description:
                                                                     "The read \
                                                                      fails."
                                                                   ~type_:
                                                                     [ Object ]
                                                                   ~properties:
                                                                     [
                                                                       ( "fails",
                                                                         Author
                                                                         .schema
                                                                           ~description:
                                                                             "The \
                                                                              read \
                                                                              fails."
                                                                           ~type_:
                                                                             [
                                                                               Boolean;
                                                                             ]
                                                                           ~enum:
                                                                             [
                                                                               Bool_literal
                                                                                true;
                                                                             ]
                                                                           () );
                                                                     ]
                                                                   ~required:
                                                                     [ "fails" ]
                                                                   ~additional_properties:
                                                                     (Boolean_schema
                                                                        false)
                                                                   ();
                                                               ]
                                                             () );
                                                         ( "view",
                                                           Author.schema
                                                             ~description:
                                                               "What the views \
                                                                answer for the \
                                                                resource: a \
                                                                view, or null."
                                                             ~one_of:
                                                               [
                                                                 Author.schema
                                                                   ~title:
                                                                     "Answers"
                                                                   ~description:
                                                                     "What the \
                                                                      store \
                                                                      answers."
                                                                   ~type_:
                                                                     [ Object ]
                                                                   ~properties:
                                                                     [
                                                                       ( "answers",
                                                                         Author
                                                                         .schema
                                                                           ~any_of:
                                                                             [
                                                                               Author
                                                                               .schema
                                                                                ~ref_:
                                                                                (
                                                                                Author
                                                                                .ref
                                                                                Resource_view
                                                                                .v)
                                                                                ();
                                                                               Author
                                                                               .schema
                                                                                ~type_:
                                                                                [
                                                                                Null;
                                                                                ]
                                                                                ();
                                                                             ]
                                                                           () );
                                                                     ]
                                                                   ~required:
                                                                     [
                                                                       "answers";
                                                                     ]
                                                                   ~additional_properties:
                                                                     (Boolean_schema
                                                                        false)
                                                                   ();
                                                                 Author.schema
                                                                   ~title:
                                                                     "Fails"
                                                                   ~description:
                                                                     "The read \
                                                                      fails."
                                                                   ~type_:
                                                                     [ Object ]
                                                                   ~properties:
                                                                     [
                                                                       ( "fails",
                                                                         Author
                                                                         .schema
                                                                           ~description:
                                                                             "The \
                                                                              read \
                                                                              fails."
                                                                           ~type_:
                                                                             [
                                                                               Boolean;
                                                                             ]
                                                                           ~enum:
                                                                             [
                                                                               Bool_literal
                                                                                true;
                                                                             ]
                                                                           () );
                                                                     ]
                                                                   ~required:
                                                                     [ "fails" ]
                                                                   ~additional_properties:
                                                                     (Boolean_schema
                                                                        false)
                                                                   ();
                                                               ]
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "resource"; "graph" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ())
                                                () );
                                          ]
                                        ~required:
                                          [ "filters"; "semanticFloor"; "page" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                      Author.schema ~title:"Fails"
                                        ~description:"A search that fails."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "filters",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref
                                                     Match_resources_request.v)
                                                () );
                                            ( "semanticFloor",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref_at
                                                     Librarian_config.v
                                                     "/properties/search/properties/semanticFloor")
                                                () );
                                            ( "graph",
                                              Author.schema
                                                ~ref_:
                                                  (Author.local
                                                     "/properties/cases/items/oneOf/0/properties/search/oneOf/0/properties/graph")
                                                () );
                                            ( "embedding",
                                              Author.schema
                                                ~ref_:
                                                  (Author.local
                                                     "/properties/cases/items/oneOf/0/properties/search/oneOf/0/properties/embedding")
                                                () );
                                            ( "index",
                                              Author.schema
                                                ~ref_:
                                                  (Author.local
                                                     "/properties/cases/items/oneOf/0/properties/search/oneOf/0/properties/index")
                                                () );
                                            ( "hydrated",
                                              Author.schema
                                                ~ref_:
                                                  (Author.local
                                                     "/properties/cases/items/oneOf/0/properties/search/oneOf/0/properties/hydrated")
                                                () );
                                            ( "fails",
                                              Author.schema
                                                ~description:"The search fails."
                                                ~type_:[ Boolean ]
                                                ~enum:[ Bool_literal true ] ()
                                            );
                                          ]
                                        ~required:
                                          [
                                            "filters"; "semanticFloor"; "fails";
                                          ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                            ]
                          ~required:[ "why"; "search" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Preview" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "preview",
                                Author.schema
                                  ~description:
                                    "The previews of a lexical page's \
                                     resources."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resources",
                                        Author.schema
                                          ~description:"The resources."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Resource_descriptor.v)
                                               ())
                                          () );
                                      ( "served",
                                        Author.schema
                                          ~description:
                                            "What a read of a resource's bytes \
                                             answers, by the resource's id."
                                          ~type_:[ Object ]
                                          ~additional_properties:
                                            (Author.schema
                                               ~one_of:
                                                 [
                                                   Author.schema
                                                     ~title:"Answers"
                                                     ~description:
                                                       "A read that answers."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "text",
                                                           Author.schema
                                                             ~description:
                                                               "The text the \
                                                                bytes are, in \
                                                                UTF-8."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "contentType",
                                                           Author.schema
                                                             ~description:
                                                               "The content \
                                                                type the bytes \
                                                                are served \
                                                                with."
                                                             ~type_:[ String ]
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "text"; "contentType" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                   Author.schema ~title:"Fails"
                                                     ~description:
                                                       "A read that fails."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "fails",
                                                           Author.schema
                                                             ~description:
                                                               "The read fails."
                                                             ~type_:[ Boolean ]
                                                             ~enum:
                                                               [
                                                                 Bool_literal
                                                                   true;
                                                               ] () );
                                                       ]
                                                     ~required:[ "fails" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                 ]
                                               ())
                                          () );
                                      ( "previews",
                                        Author.schema
                                          ~description:
                                            "The `content` each resource is \
                                             given, in the order of \
                                             `resources`, and null for one \
                                             that is given none."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~type_:[ String; Null ] ())
                                          () );
                                    ]
                                  ~required:
                                    [ "resources"; "served"; "previews" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "preview" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
