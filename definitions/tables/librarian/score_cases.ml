open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_score_cases

let v =
  Author.table "librarian" "score-cases" ~stamp
    {
      comment =
        "What a reference search answers, as every implementation of the \
         Librarian must answer it: a request, what each source the search \
         reads answers, and the candidates in order, each with its score and \
         the reason given for it. Every Librarian runs every case and fails on \
         a difference, in whatever language it is written. WHAT A CASE STATES. \
         `request` is the payload of `match:search-requested`. `now` is the \
         moment the search is made: recency is counted from it, so a runner \
         sets its clock to it. `resources` describes each resource the case \
         names; a source that has a resource answers this description of it. \
         `graph.byName` is what the graph's listing by name answers, as ids in \
         the order it answers them, or `fails` with the failure's message. \
         `graph.byEntityType` is what its listing by entity type answers; it \
         is absent when that listing is not asked. `graph.byId` states, for \
         each id the graph is asked to give the description of, whether the \
         description is `held` or `absent`, or that the read `fails`. `views` \
         states, for each id the view store is asked for, whether the view is \
         `held` or `absent`. No other id is asked of either. `vectors` is what \
         the vector index answers: its `hits` in the order it answers them, \
         each a resource's id and a score, or `fails`; it is absent when the \
         index is not asked. `model` is absent when the model is not asked. \
         Otherwise `shown` is the ids of the candidates it is asked to score, \
         in the order they are numbered from 1, and `answers` is the array of \
         elements it answers, each a `candidate`, by its number, and a \
         `score`, or `fails` says it does not answer. `term` is the search \
         term the sources are asked with. `results` is the `response` of \
         `match:search-results`: each candidate is the description of its \
         resource with `score` and `matchReason` added, and a case states its \
         id and those two. `failed` is the `message` of `match:search-failed`, \
         and such a case states only what is needed to reach it. Either reply \
         carries the request's `referenceId`. THE TERM is the focus's selected \
         text and its hint, each left out when it is absent or empty, joined \
         by one space. THE SOURCES. The graph's listing by name is asked for \
         at most 20 resources by the term, whatever the term is. Its listing \
         by entity type is asked for at most 50 resources of the context's \
         entity types (`metadata.entityTypes`), and only when the context has \
         any. The neighbours are the resources the context's graph connects \
         the request's resource to: each is asked of the graph by id, and of \
         the view store when the graph has none or its read fails; a neighbour \
         neither holds is no candidate. The vector index is asked for at most \
         40 hits that score 0.4 or more against the embedding of the term, of \
         chunks of any resource but the request's own, and only when the term \
         is not blank: empty, or white space alone. An index that fails has \
         answered no hits. Each hit's resource is read as a neighbour's is, \
         and a hit neither store holds is no candidate. A resource is one \
         candidate however many sources found it, and it is found by each \
         source that answered it: by name, by entity type, as a neighbour, by \
         the vector index. The request's own resource is no candidate, \
         whichever source answers it. THE SCORE is the sum of these, rounded \
         to two decimals. Entity types, only when the context and the \
         candidate each have any: 30 times the types they share divided by the \
         distinct types of both together, and for each shared type 5 divided \
         by the base-2 logarithm of one more than the type's frequency \
         (`metadata.entityTypeFrequencies`; a type with no stated frequency, \
         or with one below 1, counts as seen once). Connection: 20 when the \
         graph connects the request's resource to the candidate both ways, 10 \
         when it connects it one way. Name, the candidate's name and the term \
         compared without regard to the case of letters: 25 when they are \
         equal, else 15 when the name begins with the term, else 10 when the \
         name has the term in it; a blank term matches no name. Recency, for a \
         candidate that states `dateCreated`: 5 times one less the candidate's \
         age in days divided by 30, nothing from thirty days on, and nothing \
         for a date after the moment of the search. Vector index: 25 times the \
         hit's score, and of several hits of one resource the highest of their \
         scores. What cites the request's resource adds nothing to any \
         candidate. Several sources: 3 for each source that found the \
         candidate, when more than one did. THE REASON is these, in this \
         order, joined by `; `: `entity types: ` and the shared types in the \
         context's order, joined by `, `; `bidirectional connection` or \
         `connected`; `exact name match`, `prefix name match` or `contains \
         name match`; `semantic similarity` for a vector hit; and the count of \
         sources followed by ` retrieval sources`, when more than one found \
         it. A candidate with none of these has the reason `candidate`. THE \
         MODEL is asked once, unless the request states `useSemanticScoring` \
         as false or there is no candidate. It is shown the twenty candidates \
         of the highest scores, or all of them when there are fewer, numbered \
         from 1 with the highest score first, and those of one score in the \
         order they were found. Each score it gives a candidate it was shown \
         adds 25 times that score, and the sum is rounded to two decimals \
         again; a score above 0.5 adds `semantic match` to the reason, and is \
         the whole reason of a candidate whose reason was `candidate`. A model \
         that fails, or whose reply states no score, leaves the scores as they \
         were. THE ORDER is by score, the highest first. Candidates of one \
         score stay in the order they were found: the listing by name, the \
         listing by entity type, the neighbours in the order of the graph's \
         edges, the vector index's hits. When the request states a `limit`, \
         the answer is that many of the first candidates at most. FAILURES. A \
         focus that is not an annotation is answered on `match:search-failed`, \
         and no source is asked. So is a search whose listing by name fails, \
         with the failure's message. A `limit` is 1 to 200 by the request's \
         schema, so no case states one outside it. What the prompt says and \
         how a reply is read are not this table's. Add a case here before \
         changing an implementation.";
      cases =
        [
          Results
            {
              why =
                "a resource found by name alone, whose name is the term in \
                 other letter case, is an exact name match";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "black hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "black hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                ];
            };
          Results
            {
              why =
                "a name equal to the term outranks one that begins with it, \
                 which outranks one that has it within, which outranks one \
                 found by name that has no such match: the answer is ordered \
                 by score and not as the listing answered";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc
                                    [
                                      ("before", `String "the band of ");
                                      ("text", `String "Black Hawk");
                                      ("after", `String " crossed the river");
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-hawk");
                      ("name", `String "Hawk, Black (Sauk leader)");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-hawk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name =
                    Some (Array [ "res-hawk"; "res-auto"; "res-war"; "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                  {
                    id = "res-war";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-auto";
                    score = 1e+01;
                    match_reason = "contains name match";
                  };
                  { id = "res-hawk"; score = 0.; match_reason = "candidate" };
                ];
            };
          Results
            {
              why =
                "the term is the selected text and the hint joined by a space, \
                 and a name is matched against the whole of it";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                                ("userHint", `String "Sauk leader");
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk Sauk leader";
              views = None;
              model = None;
              results =
                [ { id = "res-bh"; score = 0.; match_reason = "candidate" } ];
            };
          Results
            {
              why =
                "a focus with a hint and no selected text is searched by the \
                 hint alone";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ("userHint", `String "Keokuk");
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-keokuk" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Keokuk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                ];
            };
          Results
            {
              why =
                "a focus with no selected text and no hint has the empty term: \
                 the listing by name is asked with it, the vector index is not \
                 asked, and with no candidate the model is not asked and the \
                 answer is empty";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources = [];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = None;
              term = "";
              views = None;
              model = None;
              results = [];
            };
          Results
            {
              why =
                "a term of white space alone is blank: the vector index is not \
                 asked, and a neighbour is still a candidate";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ("selected", `Assoc [ ("text", `String " ") ]);
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held) ];
                };
              vectors = None;
              term = " ";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 1e+01;
                    match_reason = "connected";
                  };
                ];
            };
          Results
            {
              why =
                "a resource the graph connects the request's resource to one \
                 way is a candidate, and connected";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 1e+01;
                    match_reason = "connected";
                  };
                ];
            };
          Results
            {
              why =
                "a resource connected both ways scores twice what one \
                 connected one way does";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool true);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 2e+01;
                    match_reason = "bidirectional connection";
                  };
                ];
            };
          Results
            {
              why =
                "two resources cite the request's resource, and no candidate \
                 gains from them: a neighbour scores what its connection gives \
                 it";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-citer-1");
                                          ("type", `String "resource");
                                          ("label", `String "Citer 1");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "ann-cite-1");
                                          ("type", `String "annotation");
                                          ("label", `String "linking");
                                          ( "annotation",
                                            `Assoc
                                              [
                                                ( "@context",
                                                  `String
                                                    "http://www.w3.org/ns/anno.jsonld"
                                                );
                                                ("type", `String "Annotation");
                                                ("id", `String "ann-cite-1");
                                                ("motivation", `String "linking");
                                                ( "target",
                                                  `Assoc
                                                    [
                                                      ( "source",
                                                        `String "res-citer-1" );
                                                    ] );
                                                ( "body",
                                                  `Assoc
                                                    [
                                                      ( "type",
                                                        `String
                                                          "SpecificResource" );
                                                      ( "source",
                                                        `String "res-main" );
                                                    ] );
                                                ( "created",
                                                  `String
                                                    "2025-06-01T00:00:00.000Z"
                                                );
                                              ] );
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-citer-2");
                                          ("type", `String "resource");
                                          ("label", `String "Citer 2");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "ann-cite-2");
                                          ("type", `String "annotation");
                                          ("label", `String "linking");
                                          ( "annotation",
                                            `Assoc
                                              [
                                                ( "@context",
                                                  `String
                                                    "http://www.w3.org/ns/anno.jsonld"
                                                );
                                                ("type", `String "Annotation");
                                                ("id", `String "ann-cite-2");
                                                ("motivation", `String "linking");
                                                ( "target",
                                                  `Assoc
                                                    [
                                                      ( "source",
                                                        `String "res-citer-2" );
                                                    ] );
                                                ( "body",
                                                  `Assoc
                                                    [
                                                      ( "type",
                                                        `String
                                                          "SpecificResource" );
                                                      ( "source",
                                                        `String "res-main" );
                                                    ] );
                                                ( "created",
                                                  `String
                                                    "2025-06-01T00:00:00.000Z"
                                                );
                                              ] );
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                      `Assoc
                                        [
                                          ("source", `String "ann-cite-1");
                                          ("target", `String "res-citer-1");
                                          ("type", `String "annotation-of");
                                        ];
                                      `Assoc
                                        [
                                          ("source", `String "ann-cite-1");
                                          ("target", `String "res-main");
                                          ("type", `String "cites");
                                        ];
                                      `Assoc
                                        [
                                          ("source", `String "ann-cite-2");
                                          ("target", `String "res-citer-2");
                                          ("type", `String "annotation-of");
                                        ];
                                      `Assoc
                                        [
                                          ("source", `String "ann-cite-2");
                                          ("target", `String "res-main");
                                          ("type", `String "cites");
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-war" ]);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-war";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-keokuk";
                    score = 1e+01;
                    match_reason = "connected";
                  };
                ];
            };
          Results
            {
              why =
                "a neighbour the graph does not hold yet is described from its \
                 view, and is a candidate all the same; made six days before \
                 the search, it gains 4 for recency";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-fort");
                                          ("type", `String "resource");
                                          ("label", `String "Fort Armstrong");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-fort");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fort");
                      ("name", `String "Fort Armstrong");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fort");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-25T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-fort", Absent) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = Some [ ("res-fort", Held) ];
              model = None;
              results =
                [ { id = "res-fort"; score = 14.; match_reason = "connected" } ];
            };
          Results
            {
              why =
                "a neighbour whose read of the graph fails is described from \
                 its view";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Fails) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = Some [ ("res-keokuk", Held) ];
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 1e+01;
                    match_reason = "connected";
                  };
                ];
            };
          Results
            {
              why =
                "a neighbour neither the graph nor the view store holds is no \
                 candidate, and with no candidate the model is not asked";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool true);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-gone");
                                          ("type", `String "resource");
                                          ("label", `String "res-gone");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-gone");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources = [];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-gone", Absent) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = Some [ ("res-gone", Absent) ];
              model = None;
              results = [];
            };
          Results
            {
              why =
                "each hit of the vector index scores 25 times its own score: \
                 one the graph holds, one described from its view, and one \
                 neither holds, which is no candidate";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-saukenuk");
                      ("name", `String "Saukenuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-saukenuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-rock");
                      ("name", `String "Rock Island");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-rock");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id =
                    Some
                      [
                        ("res-saukenuk", Held);
                        ("res-rock", Absent);
                        ("res-gone", Absent);
                      ];
                };
              vectors =
                Some
                  (Hits
                     {
                       hits =
                         [
                           { resource_id = "res-saukenuk"; score = 0.8 };
                           { resource_id = "res-rock"; score = 0.6 };
                           { resource_id = "res-gone"; score = 0.4 };
                         ];
                     });
              term = "Black Hawk";
              views = Some [ ("res-rock", Held); ("res-gone", Absent) ];
              model = None;
              results =
                [
                  {
                    id = "res-saukenuk";
                    score = 2e+01;
                    match_reason = "semantic similarity";
                  };
                  {
                    id = "res-rock";
                    score = 15.;
                    match_reason = "semantic similarity";
                  };
                ];
            };
          Results
            {
              why =
                "a vector index that fails has answered no hits, and the \
                 search answers from its other sources";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Fails { fails = true });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                ];
            };
          Results
            {
              why =
                "a resource found by two sources, by name and by the vector \
                 index, is one candidate and gains 3 for each source";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = None;
                  by_id = Some [ ("res-bh", Held) ];
                };
              vectors =
                Some
                  (Hits { hits = [ { resource_id = "res-bh"; score = 0.8 } ] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 51.;
                    match_reason =
                      "exact name match; semantic similarity; 2 retrieval \
                       sources";
                  };
                ];
            };
          Results
            {
              why =
                "a resource found by all four sources has every term of the \
                 score but recency, and its reason states them in their order";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-bh");
                                          ("type", `String "resource");
                                          ("label", `String "Black Hawk");
                                          ( "entityTypes",
                                            `List [ `String "Person" ] );
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-bh");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool true);
                                        ];
                                    ] );
                              ] );
                          ( "metadata",
                            `Assoc
                              [
                                ("entityTypes", `List [ `String "Person" ]);
                                ( "entityTypeFrequencies",
                                  `Assoc [ ("Person", `Int 3) ] );
                              ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ("entityTypes", `List [ `String "Person" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = Some [ "res-bh" ];
                  by_id = Some [ ("res-bh", Held) ];
                };
              vectors =
                Some
                  (Hits { hits = [ { resource_id = "res-bh"; score = 0.8 } ] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 109.5;
                    match_reason =
                      "entity types: Person; bidirectional connection; exact \
                       name match; semantic similarity; 4 retrieval sources";
                  };
                ];
            };
          Results
            {
              why =
                "a candidate with the context's one entity type, a type seen \
                 three times: 30 for the whole overlap and 2.5 for the type";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ( "metadata",
                            `Assoc
                              [
                                ("entityTypes", `List [ `String "Person" ]);
                                ( "entityTypeFrequencies",
                                  `Assoc [ ("Person", `Int 3) ] );
                              ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ("entityTypes", `List [ `String "Person" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = Some [ "res-keokuk" ];
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 32.5;
                    match_reason = "entity types: Person";
                  };
                ];
            };
          Results
            {
              why =
                "an entity type the context states no frequency for counts as \
                 a type seen once, and adds 5";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ( "metadata",
                            `Assoc
                              [ ("entityTypes", `List [ `String "Person" ]) ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ("entityTypes", `List [ `String "Person" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = Some [ "res-keokuk" ];
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 35.;
                    match_reason = "entity types: Person";
                  };
                ];
            };
          Results
            {
              why =
                "the overlap is the shared types over all the types of both, \
                 and a rare type weighs more than a common one: sharing the \
                 rare one of two outranks sharing the common one, sharing both \
                 outranks either, and types of its own that the context lacks \
                 lower a candidate";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ( "metadata",
                            `Assoc
                              [
                                ( "entityTypes",
                                  `List [ `String "Person"; `String "Leader" ]
                                );
                                ( "entityTypeFrequencies",
                                  `Assoc
                                    [ ("Person", `Int 15); ("Leader", `Int 1) ]
                                );
                              ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-wide");
                      ("name", `String "Meskwaki");
                      ( "entityTypes",
                        `List
                          [ `String "Person"; `String "Place"; `String "Tribe" ]
                      );
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-wide");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-person");
                      ("name", `String "Antoine LeClaire");
                      ("entityTypes", `List [ `String "Person" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-person");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-leader");
                      ("name", `String "Sauk council");
                      ("entityTypes", `List [ `String "Leader" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-leader");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "entityTypes",
                        `List [ `String "Leader"; `String "Person" ] );
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type =
                    Some
                      [ "res-wide"; "res-person"; "res-leader"; "res-keokuk" ];
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 36.25;
                    match_reason = "entity types: Person, Leader";
                  };
                  {
                    id = "res-leader";
                    score = 2e+01;
                    match_reason = "entity types: Leader";
                  };
                  {
                    id = "res-person";
                    score = 16.25;
                    match_reason = "entity types: Person";
                  };
                  {
                    id = "res-wide";
                    score = 8.75;
                    match_reason = "entity types: Person";
                  };
                ];
            };
          Results
            {
              why =
                "entity types add nothing to a candidate that shares none with \
                 the context, nor to one that has none";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ( "metadata",
                            `Assoc
                              [
                                ("entityTypes", `List [ `String "Person" ]);
                                ( "entityTypeFrequencies",
                                  `Assoc [ ("Person", `Int 3) ] );
                              ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-park");
                      ("name", `String "Black Hawk State Park");
                      ("entityTypes", `List [ `String "Place" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-park");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-park"; "res-bh" ]);
                  by_entity_type = Some [];
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                  {
                    id = "res-park";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                ];
            };
          Results
            {
              why =
                "inside thirty days a newer resource gains more: 5 when it is \
                 made at the moment of the search, 4 at six days, 2.5 at \
                 fifteen";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-rock");
                                          ("type", `String "resource");
                                          ("label", `String "Rock Island");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-saukenuk");
                                          ("type", `String "resource");
                                          ("label", `String "Saukenuk");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-rock");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-saukenuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-rock");
                      ("name", `String "Rock Island");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-rock");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-16T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-saukenuk");
                      ("name", `String "Saukenuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-saukenuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-25T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-31T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id =
                    Some
                      [
                        ("res-rock", Held);
                        ("res-saukenuk", Held);
                        ("res-keokuk", Held);
                      ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  { id = "res-keokuk"; score = 15.; match_reason = "connected" };
                  {
                    id = "res-saukenuk";
                    score = 14.;
                    match_reason = "connected";
                  };
                  { id = "res-rock"; score = 12.5; match_reason = "connected" };
                ];
            };
          Results
            {
              why =
                "recency adds nothing to a resource made thirty days before \
                 the search, nor to one made forty-five days before it";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-saukenuk");
                                          ("type", `String "resource");
                                          ("label", `String "Saukenuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-saukenuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool true);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-saukenuk");
                      ("name", `String "Saukenuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-saukenuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-02-14T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held); ("res-saukenuk", Held) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-saukenuk";
                    score = 2e+01;
                    match_reason = "bidirectional connection";
                  };
                  {
                    id = "res-keokuk";
                    score = 1e+01;
                    match_reason = "connected";
                  };
                ];
            };
          Results
            {
              why = "recency adds nothing to a resource that states no date";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 1e+01;
                    match_reason = "connected";
                  };
                ];
            };
          Results
            {
              why =
                "a limit of two answers the two candidates of the highest \
                 score, and not the first two a source answered";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("limit", `Int 2);
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-hawk");
                      ("name", `String "Hawk, Black (Sauk leader)");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-hawk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name =
                    Some (Array [ "res-hawk"; "res-auto"; "res-war"; "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                  {
                    id = "res-war";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                ];
            };
          Results
            {
              why =
                "a request that does not state `useSemanticScoring` has the \
                 model asked: each score adds 25 times itself, a score above \
                 0.5 adds `semantic match` to the reason, and a score of 0.5 \
                 does not";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh"; "res-war"; "res-auto" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model =
                Some
                  (Answers
                     {
                       shown = [ "res-bh"; "res-war"; "res-auto" ];
                       answers =
                         [
                           { candidate = 1.; score = 0.8 };
                           { candidate = 2.; score = 0.5 };
                           { candidate = 3.; score = 0.51 };
                         ];
                     });
              results =
                [
                  {
                    id = "res-bh";
                    score = 45.;
                    match_reason = "exact name match; semantic match";
                  };
                  {
                    id = "res-war";
                    score = 27.5;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-auto";
                    score = 22.75;
                    match_reason = "contains name match; semantic match";
                  };
                ];
            };
          Results
            {
              why =
                "the answer is ordered after the model's scores are added: the \
                 candidate that scored least before them is first";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool true);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh"; "res-war"; "res-auto" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model =
                Some
                  (Answers
                     {
                       shown = [ "res-bh"; "res-war"; "res-auto" ];
                       answers =
                         [
                           { candidate = 1.; score = 0.2 };
                           { candidate = 2.; score = 0.4 };
                           { candidate = 3.; score = 0.9 };
                         ];
                     });
              results =
                [
                  {
                    id = "res-auto";
                    score = 32.5;
                    match_reason = "contains name match; semantic match";
                  };
                  {
                    id = "res-bh";
                    score = 3e+01;
                    match_reason = "exact name match";
                  };
                  {
                    id = "res-war";
                    score = 25.;
                    match_reason = "prefix name match";
                  };
                ];
            };
          Results
            {
              why =
                "a model that fails leaves every score as it was, and the \
                 search still answers";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool true);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh"; "res-war"; "res-auto" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model =
                Some
                  (Fails
                     {
                       shown = [ "res-bh"; "res-war"; "res-auto" ];
                       fails = true;
                     });
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                  {
                    id = "res-war";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-auto";
                    score = 1e+01;
                    match_reason = "contains name match";
                  };
                ];
            };
          Results
            {
              why = "a reply that states no score leaves every score as it was";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool true);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh"; "res-war"; "res-auto" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model =
                Some
                  (Answers
                     {
                       shown = [ "res-bh"; "res-war"; "res-auto" ];
                       answers = [];
                     });
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                  {
                    id = "res-war";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-auto";
                    score = 1e+01;
                    match_reason = "contains name match";
                  };
                ];
            };
          Results
            {
              why =
                "a request that states `useSemanticScoring` as false has no \
                 model asked";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-war");
                      ("name", `String "Black Hawk War");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-war");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh"; "res-war"; "res-auto" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                  {
                    id = "res-war";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-auto";
                    score = 1e+01;
                    match_reason = "contains name match";
                  };
                ];
            };
          Results
            {
              why =
                "of twenty-one candidates the model is shown twenty: a score \
                 it gives the twentieth counts, and an element of its reply \
                 numbered 21 names no candidate and adds nothing. Each \
                 candidate shares the context's one entity type, seen 31 \
                 times, for 31; they were made a day and a half apart, the \
                 first at the moment of the search, so recency gives the first \
                 5 and each one after it a quarter less";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool true);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc
                                    [ ("text", `String "the treaty of 1804") ]
                                );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ( "metadata",
                            `Assoc
                              [
                                ("entityTypes", `List [ `String "Treaty" ]);
                                ( "entityTypeFrequencies",
                                  `Assoc [ ("Treaty", `Int 31) ] );
                              ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-01");
                      ("name", `String "Treaty no. 1");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-01");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-31T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-02");
                      ("name", `String "Treaty no. 2");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-02");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-29T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-03");
                      ("name", `String "Treaty no. 3");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-03");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-28T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-04");
                      ("name", `String "Treaty no. 4");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-04");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-26T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-05");
                      ("name", `String "Treaty no. 5");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-05");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-25T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-06");
                      ("name", `String "Treaty no. 6");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-06");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-23T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-07");
                      ("name", `String "Treaty no. 7");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-07");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-22T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-08");
                      ("name", `String "Treaty no. 8");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-08");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-20T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-09");
                      ("name", `String "Treaty no. 9");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-09");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-19T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-10");
                      ("name", `String "Treaty no. 10");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-10");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-17T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-11");
                      ("name", `String "Treaty no. 11");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-11");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-16T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-12");
                      ("name", `String "Treaty no. 12");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-12");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-14T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-13");
                      ("name", `String "Treaty no. 13");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-13");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-13T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-14");
                      ("name", `String "Treaty no. 14");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-14");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-11T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-15");
                      ("name", `String "Treaty no. 15");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-15");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-10T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-16");
                      ("name", `String "Treaty no. 16");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-16");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-08T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-17");
                      ("name", `String "Treaty no. 17");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-17");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-07T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-18");
                      ("name", `String "Treaty no. 18");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-18");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-05T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-19");
                      ("name", `String "Treaty no. 19");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-19");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-04T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-20");
                      ("name", `String "Treaty no. 20");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-20");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-02T12:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-treaty-21");
                      ("name", `String "Treaty no. 21");
                      ("entityTypes", `List [ `String "Treaty" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-treaty-21");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-03-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type =
                    Some
                      [
                        "res-treaty-01";
                        "res-treaty-02";
                        "res-treaty-03";
                        "res-treaty-04";
                        "res-treaty-05";
                        "res-treaty-06";
                        "res-treaty-07";
                        "res-treaty-08";
                        "res-treaty-09";
                        "res-treaty-10";
                        "res-treaty-11";
                        "res-treaty-12";
                        "res-treaty-13";
                        "res-treaty-14";
                        "res-treaty-15";
                        "res-treaty-16";
                        "res-treaty-17";
                        "res-treaty-18";
                        "res-treaty-19";
                        "res-treaty-20";
                        "res-treaty-21";
                      ];
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "the treaty of 1804";
              views = None;
              model =
                Some
                  (Answers
                     {
                       shown =
                         [
                           "res-treaty-01";
                           "res-treaty-02";
                           "res-treaty-03";
                           "res-treaty-04";
                           "res-treaty-05";
                           "res-treaty-06";
                           "res-treaty-07";
                           "res-treaty-08";
                           "res-treaty-09";
                           "res-treaty-10";
                           "res-treaty-11";
                           "res-treaty-12";
                           "res-treaty-13";
                           "res-treaty-14";
                           "res-treaty-15";
                           "res-treaty-16";
                           "res-treaty-17";
                           "res-treaty-18";
                           "res-treaty-19";
                           "res-treaty-20";
                         ];
                       answers =
                         [
                           { candidate = 2e+01; score = 0.8 };
                           { candidate = 21.; score = 1. };
                         ];
                     });
              results =
                [
                  {
                    id = "res-treaty-20";
                    score = 51.25;
                    match_reason = "entity types: Treaty; semantic match";
                  };
                  {
                    id = "res-treaty-01";
                    score = 36.;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-02";
                    score = 35.75;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-03";
                    score = 35.5;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-04";
                    score = 35.25;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-05";
                    score = 35.;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-06";
                    score = 34.75;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-07";
                    score = 34.5;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-08";
                    score = 34.25;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-09";
                    score = 34.;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-10";
                    score = 33.75;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-11";
                    score = 33.5;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-12";
                    score = 33.25;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-13";
                    score = 33.;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-14";
                    score = 32.75;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-15";
                    score = 32.5;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-16";
                    score = 32.25;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-17";
                    score = 32.;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-18";
                    score = 31.75;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-19";
                    score = 31.5;
                    match_reason = "entity types: Treaty";
                  };
                  {
                    id = "res-treaty-21";
                    score = 31.;
                    match_reason = "entity types: Treaty";
                  };
                ];
            };
          Results
            {
              why =
                "two candidates of one score stay in the order they were \
                 found: the one the listing by name answered is before the \
                 neighbour";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                      `Assoc
                                        [
                                          ("id", `String "res-keokuk");
                                          ("type", `String "resource");
                                          ("label", `String "Keokuk");
                                        ];
                                    ] );
                                ( "edges",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "res-main");
                                          ("target", `String "res-keokuk");
                                          ("type", `String "link");
                                          ("bidirectional", `Bool false);
                                        ];
                                    ] );
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-auto");
                      ("name", `String "Autobiography of Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-auto");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-auto" ]);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held) ];
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-auto";
                    score = 1e+01;
                    match_reason = "contains name match";
                  };
                  {
                    id = "res-keokuk";
                    score = 1e+01;
                    match_reason = "connected";
                  };
                ];
            };
          Results
            {
              why =
                "an empty term matches no name: a resource the listing by name \
                 answers for it has no name match, though every name begins \
                 with the empty text";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = None;
              term = "";
              views = None;
              model = None;
              results =
                [ { id = "res-bh"; score = 0.; match_reason = "candidate" } ];
            };
          Results
            {
              why =
                "a term of white space alone matches no name either: a name \
                 that has a space in it does not have the term in it";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ("selected", `Assoc [ ("text", `String " ") ]);
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = None;
              term = " ";
              views = None;
              model = None;
              results =
                [ { id = "res-bh"; score = 0.; match_reason = "candidate" } ];
            };
          Results
            {
              why =
                "an entity type whose stated frequency is 0 counts as a type \
                 seen once, and adds 5";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ( "metadata",
                            `Assoc
                              [
                                ("entityTypes", `List [ `String "Person" ]);
                                ( "entityTypeFrequencies",
                                  `Assoc [ ("Person", `Int 0) ] );
                              ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ("entityTypes", `List [ `String "Person" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = Some [ "res-keokuk" ];
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 35.;
                    match_reason = "entity types: Person";
                  };
                ];
            };
          Results
            {
              why =
                "recency adds nothing to a resource whose date is after the \
                 moment of the search";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2026-04-02T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-bh" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                ];
            };
          Results
            {
              why =
                "of two hits of one resource the higher score counts, though \
                 the index answered the lower one last, and the resource is \
                 one candidate";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-keokuk");
                      ("name", `String "Keokuk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-keokuk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array []);
                  by_entity_type = None;
                  by_id = Some [ ("res-keokuk", Held) ];
                };
              vectors =
                Some
                  (Hits
                     {
                       hits =
                         [
                           { resource_id = "res-keokuk"; score = 0.8 };
                           { resource_id = "res-keokuk"; score = 0.6 };
                         ];
                     });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-keokuk";
                    score = 2e+01;
                    match_reason = "semantic similarity";
                  };
                ];
            };
          Results
            {
              why =
                "the request's own resource is no candidate, though the \
                 listing by name and the listing by entity type each answer it";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ( "metadata",
                            `Assoc
                              [ ("entityTypes", `List [ `String "Tribe" ]) ] );
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-main");
                      ("name", `String "Sauk history");
                      ("entityTypes", `List [ `String "Tribe" ]);
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-main");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-bh");
                      ("name", `String "Black Hawk");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-bh");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-main"; "res-bh" ]);
                  by_entity_type = Some [ "res-main" ];
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model = None;
              results =
                [
                  {
                    id = "res-bh";
                    score = 25.;
                    match_reason = "exact name match";
                  };
                ];
            };
          Results
            {
              why =
                "a score above 0.5 from the model is the whole reason of a \
                 candidate that had none: `semantic match`, with no \
                 `candidate` before it";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-hawk");
                      ("name", `String "Hawk, Black (Sauk leader)");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-hawk");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name = Some (Array [ "res-hawk" ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Black Hawk";
              views = None;
              model =
                Some
                  (Answers
                     {
                       shown = [ "res-hawk" ];
                       answers = [ { candidate = 1.; score = 0.8 } ];
                     });
              results =
                [
                  {
                    id = "res-hawk";
                    score = 2e+01;
                    match_reason = "semantic match";
                  };
                ];
            };
          Results
            {
              why =
                "the model is shown the twenty candidates of the highest \
                 scores, and not the first twenty found: of twenty-one the \
                 listing by name answers, the first has no name match and \
                 scores least, so the other twenty are shown, and the score \
                 the reply gives candidate 1 is the second one found's";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool true);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ("selected", `Assoc [ ("text", `String "Fox") ]);
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources =
                [
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-00");
                      ("name", `String "Sauk council");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-00");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-01");
                      ("name", `String "Fox band 01");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-01");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-02");
                      ("name", `String "Fox band 02");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-02");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-03");
                      ("name", `String "Fox band 03");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-03");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-04");
                      ("name", `String "Fox band 04");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-04");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-05");
                      ("name", `String "Fox band 05");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-05");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-06");
                      ("name", `String "Fox band 06");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-06");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-07");
                      ("name", `String "Fox band 07");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-07");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-08");
                      ("name", `String "Fox band 08");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-08");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-09");
                      ("name", `String "Fox band 09");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-09");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-10");
                      ("name", `String "Fox band 10");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-10");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-11");
                      ("name", `String "Fox band 11");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-11");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-12");
                      ("name", `String "Fox band 12");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-12");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-13");
                      ("name", `String "Fox band 13");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-13");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-14");
                      ("name", `String "Fox band 14");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-14");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-15");
                      ("name", `String "Fox band 15");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-15");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-16");
                      ("name", `String "Fox band 16");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-16");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-17");
                      ("name", `String "Fox band 17");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-17");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-18");
                      ("name", `String "Fox band 18");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-18");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-19");
                      ("name", `String "Fox band 19");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-19");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                  `Assoc
                    [
                      ("@context", `String "https://schema.org/");
                      ("@id", `String "res-fox-20");
                      ("name", `String "Fox band 20");
                      ( "representations",
                        `List
                          [
                            `Assoc
                              [
                                ("mediaType", `String "text/markdown");
                                ("checksum", `String "sha256:res-fox-20");
                                ("rel", `String "original");
                              ];
                          ] );
                      ("dateCreated", `String "2025-06-01T00:00:00.000Z");
                    ];
                ];
              graph =
                {
                  by_name =
                    Some
                      (Array
                         [
                           "res-fox-00";
                           "res-fox-01";
                           "res-fox-02";
                           "res-fox-03";
                           "res-fox-04";
                           "res-fox-05";
                           "res-fox-06";
                           "res-fox-07";
                           "res-fox-08";
                           "res-fox-09";
                           "res-fox-10";
                           "res-fox-11";
                           "res-fox-12";
                           "res-fox-13";
                           "res-fox-14";
                           "res-fox-15";
                           "res-fox-16";
                           "res-fox-17";
                           "res-fox-18";
                           "res-fox-19";
                           "res-fox-20";
                         ]);
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              term = "Fox";
              views = None;
              model =
                Some
                  (Answers
                     {
                       shown =
                         [
                           "res-fox-01";
                           "res-fox-02";
                           "res-fox-03";
                           "res-fox-04";
                           "res-fox-05";
                           "res-fox-06";
                           "res-fox-07";
                           "res-fox-08";
                           "res-fox-09";
                           "res-fox-10";
                           "res-fox-11";
                           "res-fox-12";
                           "res-fox-13";
                           "res-fox-14";
                           "res-fox-15";
                           "res-fox-16";
                           "res-fox-17";
                           "res-fox-18";
                           "res-fox-19";
                           "res-fox-20";
                         ];
                       answers = [ { candidate = 1.; score = 0.4 } ];
                     });
              results =
                [
                  {
                    id = "res-fox-01";
                    score = 25.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-02";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-03";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-04";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-05";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-06";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-07";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-08";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-09";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-10";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-11";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-12";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-13";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-14";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-15";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-16";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-17";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-18";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-19";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  {
                    id = "res-fox-20";
                    score = 15.;
                    match_reason = "prefix name match";
                  };
                  { id = "res-fox-00"; score = 0.; match_reason = "candidate" };
                ];
            };
          Failed
            {
              why =
                "a focus that is a resource, and not an annotation, is \
                 answered with a failure, and no source is asked";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "resource");
                                ( "resource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources = [];
              graph = { by_name = None; by_entity_type = None; by_id = None };
              vectors = None;
              failed = "Matcher expected annotation focus, received 'resource'";
            };
          Failed
            {
              why =
                "a search whose listing by name fails is answered with a \
                 failure that carries the listing's message";
              now = "2026-03-31T00:00:00.000Z";
              request =
                `Assoc
                  [
                    ("resourceId", `String "res-main");
                    ("referenceId", `String "ann-ref");
                    ("useSemanticScoring", `Bool false);
                    ( "context",
                      `Assoc
                        [
                          ( "focus",
                            `Assoc
                              [
                                ("kind", `String "annotation");
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `String "ann-ref");
                                      ("motivation", `String "linking");
                                      ( "target",
                                        `Assoc
                                          [ ("source", `String "res-main") ] );
                                      ( "created",
                                        `String "2026-03-30T12:00:00.000Z" );
                                    ] );
                                ( "sourceResource",
                                  `Assoc
                                    [
                                      ("@context", `String "https://schema.org/");
                                      ("@id", `String "res-main");
                                      ("name", `String "Sauk history");
                                      ( "representations",
                                        `List
                                          [
                                            `Assoc
                                              [
                                                ( "mediaType",
                                                  `String "text/markdown" );
                                                ( "checksum",
                                                  `String "sha256:res-main" );
                                                ("rel", `String "original");
                                              ];
                                          ] );
                                      ( "dateCreated",
                                        `String "2025-06-01T00:00:00.000Z" );
                                    ] );
                                ( "selected",
                                  `Assoc [ ("text", `String "Black Hawk") ] );
                              ] );
                          ( "graph",
                            `Assoc
                              [
                                ( "nodes",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "res-main");
                                          ("type", `String "resource");
                                          ("label", `String "Sauk history");
                                        ];
                                    ] );
                                ("edges", `List []);
                              ] );
                          ("metadata", `Assoc []);
                        ] );
                  ];
              resources = [];
              graph =
                {
                  by_name =
                    Some (Object { fails = "the graph is not reachable" });
                  by_entity_type = None;
                  by_id = None;
                };
              vectors = Some (Hits { hits = [] });
              failed = "the graph is not reachable";
            };
        ];
    }
