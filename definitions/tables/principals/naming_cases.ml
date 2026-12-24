open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Principals_naming_cases

let v =
  Author.table "principals" "naming-cases" ~stamp
    {
      comment =
        "How the principals a reply mentions are named, as every \
         implementation must name them. No stored thing carries a principal's \
         name: a person and an agent are each identified by an id, and what \
         the knowledge base calls them, the name its issuer last gave each, is \
         filled in when a reply is read. Every implementation runs every case \
         and fails on a difference, in whatever language it is written. WHAT A \
         CASE STATES. `reply` is a reply, which is any JSON. `profiles` is \
         what the knowledge base calls its principals: each one's `name` and \
         the moment it gave it (`since`), by its id, as the profiles \
         projection holds them. `named` is the reply with its principals \
         named. THE RULE. A principal is an object whose `@type` is `Person` \
         or `Software`, wherever in the reply it is: the reply itself, a \
         member of an object at any depth, an item of a list at any depth, or \
         a member of another principal. A principal whose `@id` is in \
         `profiles` has its `name` set to the name stated there, in place of \
         any name it carried. A principal whose `@id` is not in `profiles` is \
         left as it is, with the name it carried or with none. Nothing else of \
         a principal changes, and nothing else of the reply does: an object \
         whose `@type` is anything else is no principal, though its `@id` is \
         in `profiles`, and `since` is put nowhere. Add a case here before \
         changing an implementation.";
      cases =
        [
          {
            why =
              "a person with a profile, identified and not named, is given the \
               name";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "Ada Lovelace");
                      ] );
                ];
          };
          {
            why = "a reply that is itself a person is named";
            reply =
              `Assoc
                [
                  ("@type", `String "Person");
                  ("@id", `String "did:web:example.org:users:ada");
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ("@type", `String "Person");
                  ("@id", `String "did:web:example.org:users:ada");
                  ("name", `String "Ada Lovelace");
                ];
          };
          {
            why = "a person several objects deep is named";
            reply =
              `Assoc
                [
                  ( "response",
                    `Assoc
                      [
                        ( "context",
                          `Assoc
                            [
                              ( "focus",
                                `Assoc
                                  [
                                    ( "annotation",
                                      `Assoc
                                        [
                                          ("id", `String "ann-1");
                                          ( "creator",
                                            `Assoc
                                              [
                                                ("@type", `String "Person");
                                                ( "@id",
                                                  `String
                                                    "did:web:example.org:users:ada"
                                                );
                                              ] );
                                        ] );
                                  ] );
                            ] );
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "response",
                    `Assoc
                      [
                        ( "context",
                          `Assoc
                            [
                              ( "focus",
                                `Assoc
                                  [
                                    ( "annotation",
                                      `Assoc
                                        [
                                          ("id", `String "ann-1");
                                          ( "creator",
                                            `Assoc
                                              [
                                                ("@type", `String "Person");
                                                ( "@id",
                                                  `String
                                                    "did:web:example.org:users:ada"
                                                );
                                                ("name", `String "Ada Lovelace");
                                              ] );
                                        ] );
                                  ] );
                            ] );
                      ] );
                ];
          };
          {
            why =
              "a person that is an item of a list is named, and the items \
               beside it are as they were";
            reply =
              `Assoc
                [
                  ( "wasAttributedTo",
                    `List
                      [
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                        `Assoc
                          [
                            ("@type", `String "Software");
                            ( "@id",
                              `String
                                "did:web:example.org:agents:xynolog-worker" );
                            ("name", `String "anthropic model");
                            ("provider", `String "anthropic");
                            ("model", `String "model");
                          ];
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "wasAttributedTo",
                    `List
                      [
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                            ("name", `String "Ada Lovelace");
                          ];
                        `Assoc
                          [
                            ("@type", `String "Software");
                            ( "@id",
                              `String
                                "did:web:example.org:agents:xynolog-worker" );
                            ("name", `String "anthropic model");
                            ("provider", `String "anthropic");
                            ("model", `String "model");
                          ];
                      ] );
                ];
          };
          {
            why = "a reply that is a list is read item by item";
            reply =
              `List
                [
                  `Assoc
                    [
                      ("id", `String "ann-1");
                      ( "creator",
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ] );
                    ];
                  `Assoc
                    [
                      ("id", `String "ann-2");
                      ( "creator",
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:grace");
                          ] );
                    ];
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
                ( "did:web:example.org:users:grace",
                  { name = "Grace Hopper"; since = "2020-03-04T05:06:08.000Z" }
                );
              ];
            named =
              `List
                [
                  `Assoc
                    [
                      ("id", `String "ann-1");
                      ( "creator",
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                            ("name", `String "Ada Lovelace");
                          ] );
                    ];
                  `Assoc
                    [
                      ("id", `String "ann-2");
                      ( "creator",
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:grace");
                            ("name", `String "Grace Hopper");
                          ] );
                    ];
                ];
          };
          {
            why = "a person in a list inside a list inside an object is named";
            reply =
              `Assoc
                [
                  ( "rows",
                    `List
                      [
                        `List
                          [
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ];
                            `String "a string beside it";
                          ];
                        `List [ `Int 7; `Null; `Bool true ];
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "rows",
                    `List
                      [
                        `List
                          [
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                                ("name", `String "Ada Lovelace");
                              ];
                            `String "a string beside it";
                          ];
                        `List [ `Int 7; `Null; `Bool true ];
                      ] );
                ];
          };
          {
            why =
              "a reply that mentions one person in several places has each \
               named";
            reply =
              `Assoc
                [
                  ( "resources",
                    `List
                      [
                        `Assoc
                          [
                            ("@id", `String "res-1");
                            ( "wasAttributedTo",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ];
                                ] );
                          ];
                      ] );
                  ( "annotations",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "ann-1");
                            ( "creator",
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                ] );
                            ( "wasAttributedTo",
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                ] );
                          ];
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "resources",
                    `List
                      [
                        `Assoc
                          [
                            ("@id", `String "res-1");
                            ( "wasAttributedTo",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                      ("name", `String "Ada Lovelace");
                                    ];
                                ] );
                          ];
                      ] );
                  ( "annotations",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "ann-1");
                            ( "creator",
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                  ("name", `String "Ada Lovelace");
                                ] );
                            ( "wasAttributedTo",
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                  ("name", `String "Ada Lovelace");
                                ] );
                          ];
                      ] );
                ];
          };
          {
            why = "each of several people is given their own name";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:grace");
                      ] );
                  ( "wasAttributedTo",
                    `List
                      [
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:grace");
                          ];
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
                ( "did:web:example.org:users:grace",
                  { name = "Grace Hopper"; since = "2020-03-04T05:06:08.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:grace");
                        ("name", `String "Grace Hopper");
                      ] );
                  ( "wasAttributedTo",
                    `List
                      [
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:grace");
                            ("name", `String "Grace Hopper");
                          ];
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                            ("name", `String "Ada Lovelace");
                          ];
                      ] );
                ];
          };
          {
            why = "a person with no profile is left as it is, with no name";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:stranger");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:stranger");
                      ] );
                ];
          };
          {
            why = "a person with no profile keeps the name it carried";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:stranger");
                        ("name", `String "A name it carried");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:stranger");
                        ("name", `String "A name it carried");
                      ] );
                ];
          };
          {
            why =
              "in a list, the person with a profile is named and the person \
               with none beside it is left as it is";
            reply =
              `Assoc
                [
                  ( "wasAttributedTo",
                    `List
                      [
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:stranger");
                          ];
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "wasAttributedTo",
                    `List
                      [
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:stranger");
                          ];
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                            ("name", `String "Ada Lovelace");
                          ];
                      ] );
                ];
          };
          {
            why =
              "where the knowledge base calls no one anything, no one is named";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                      ] );
                ];
            profiles = [];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                      ] );
                ];
          };
          {
            why =
              "a name a person carried is replaced by the name of their \
               profile: here the carried one was an id written where a name \
               belongs";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "59523dd4-a0e3-4c1c-8c2d-7fcbe3d789dd");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "Ada Lovelace");
                      ] );
                ];
          };
          {
            why =
              "a person who already carries the name of their profile is as \
               they were";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "Ada Lovelace");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "Ada Lovelace");
                      ] );
                ];
          };
          {
            why =
              "only the name of a person changes: what else it carries is \
               kept, and the moment the name was given is put nowhere";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("nickname", `String "ada");
                        ("homepage", `String "https://example.org/ada");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("nickname", `String "ada");
                        ("homepage", `String "https://example.org/ada");
                        ("name", `String "Ada Lovelace");
                      ] );
                ];
          };
          {
            why =
              "an agent with a profile, identified and not named, is given the \
               name, as a person is, and the engine it stated is kept";
            reply =
              `Assoc
                [
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ( "@id",
                          `String "did:web:example.org:agents:xynolog-worker" );
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:agents:xynolog-worker",
                  {
                    name = "xynolog-worker";
                    since = "2020-03-04T05:06:07.000Z";
                  } );
              ];
            named =
              `Assoc
                [
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ( "@id",
                          `String "did:web:example.org:agents:xynolog-worker" );
                        ("name", `String "xynolog-worker");
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
          };
          {
            why =
              "a name an agent carried is replaced by the name of its profile: \
               here the carried one named its engine";
            reply =
              `Assoc
                [
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ( "@id",
                          `String "did:web:example.org:agents:xynolog-worker" );
                        ("name", `String "ollama gemma");
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:agents:xynolog-worker",
                  {
                    name = "xynolog-worker";
                    since = "2020-03-04T05:06:07.000Z";
                  } );
              ];
            named =
              `Assoc
                [
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ( "@id",
                          `String "did:web:example.org:agents:xynolog-worker" );
                        ("name", `String "xynolog-worker");
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
          };
          {
            why = "an agent with no profile is left as it is, with no name";
            reply =
              `Assoc
                [
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ("@id", `String "did:web:example.org:agents:stranger");
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:agents:xynolog-worker",
                  {
                    name = "xynolog-worker";
                    since = "2020-03-04T05:06:07.000Z";
                  } );
              ];
            named =
              `Assoc
                [
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ("@id", `String "did:web:example.org:agents:stranger");
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
          };
          {
            why =
              "a person and an agent in one reply are each named by their own \
               profile";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                      ] );
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ( "@id",
                          `String "did:web:example.org:agents:xynolog-worker" );
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
                ( "did:web:example.org:agents:xynolog-worker",
                  {
                    name = "xynolog-worker";
                    since = "2020-03-04T05:06:07.000Z";
                  } );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "Ada Lovelace");
                      ] );
                  ( "generator",
                    `Assoc
                      [
                        ("@type", `String "Software");
                        ( "@id",
                          `String "did:web:example.org:agents:xynolog-worker" );
                        ("name", `String "xynolog-worker");
                        ("provider", `String "ollama");
                        ("model", `String "gemma");
                      ] );
                ];
          };
          {
            why =
              "an Organization is no principal, and neither is an object that \
               states an id with a profile and no type";
            reply =
              `Assoc
                [
                  ( "publisher",
                    `Assoc
                      [
                        ("@type", `String "Organization");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "An organization");
                      ] );
                  ( "about",
                    `Assoc [ ("@id", `String "did:web:example.org:users:ada") ]
                  );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "publisher",
                    `Assoc
                      [
                        ("@type", `String "Organization");
                        ("@id", `String "did:web:example.org:users:ada");
                        ("name", `String "An organization");
                      ] );
                  ( "about",
                    `Assoc [ ("@id", `String "did:web:example.org:users:ada") ]
                  );
                ];
          };
          {
            why =
              "a person held by another person is named, and so is the one \
               that holds it";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:grace");
                        ( "knows",
                          `List
                            [
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                ];
                            ] );
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
                ( "did:web:example.org:users:grace",
                  { name = "Grace Hopper"; since = "2020-03-04T05:06:08.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:grace");
                        ( "knows",
                          `List
                            [
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                  ("name", `String "Ada Lovelace");
                                ];
                            ] );
                        ("name", `String "Grace Hopper");
                      ] );
                ];
          };
          {
            why =
              "a person held by a person with no profile is named, and the one \
               that holds it is left unnamed";
            reply =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:stranger");
                        ( "knows",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ] );
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "creator",
                    `Assoc
                      [
                        ("@type", `String "Person");
                        ("@id", `String "did:web:example.org:users:stranger");
                        ( "knows",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                              ("name", `String "Ada Lovelace");
                            ] );
                      ] );
                ];
          };
          {
            why = "a reply that mentions no principal is as it was";
            reply =
              `Assoc
                [
                  ( "annotations",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "ann-1");
                            ("motivation", `String "highlighting");
                            ("target", `Assoc [ ("source", `String "res-1") ]);
                          ];
                      ] );
                  ("total", `Int 1);
                  ("nextCursor", `Null);
                  ("complete", `Bool true);
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ( "annotations",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "ann-1");
                            ("motivation", `String "highlighting");
                            ("target", `Assoc [ ("source", `String "res-1") ]);
                          ];
                      ] );
                  ("total", `Int 1);
                  ("nextCursor", `Null);
                  ("complete", `Bool true);
                ];
          };
          {
            why =
              "a string that is a principal's id, and a member named for one, \
               are no principal: only an object typed as one is";
            reply =
              `Assoc
                [
                  ("userId", `String "did:web:example.org:users:ada");
                  ( "did:web:example.org:users:ada",
                    `Assoc [ ("role", `String "editor") ] );
                  ("@type", `String "Annotation");
                ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named =
              `Assoc
                [
                  ("userId", `String "did:web:example.org:users:ada");
                  ( "did:web:example.org:users:ada",
                    `Assoc [ ("role", `String "editor") ] );
                  ("@type", `String "Annotation");
                ];
          };
          {
            why = "a reply that is a string is as it was";
            reply = `String "did:web:example.org:users:ada";
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named = `String "did:web:example.org:users:ada";
          };
          {
            why = "a reply that is null is null";
            reply = `Null;
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named = `Null;
          };
          {
            why = "an empty object and an empty list are as they were";
            reply = `Assoc [ ("empty", `Assoc []); ("none", `List []) ];
            profiles =
              [
                ( "did:web:example.org:users:ada",
                  { name = "Ada Lovelace"; since = "2020-03-04T05:06:07.000Z" }
                );
              ];
            named = `Assoc [ ("empty", `Assoc []); ("none", `List []) ];
          };
        ];
    }
