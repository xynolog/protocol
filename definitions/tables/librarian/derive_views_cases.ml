open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_derive_views_cases

let v =
  Author.table "librarian" "derive-views-cases" ~stamp
    {
      comment =
        "The flat views read off a knowledge graph, as every implementation \
         must read them: a graph, the id of its main resource, and what the \
         main resource is connected to, what cites it and what entity types \
         the annotations on it carry. Every implementation runs every case and \
         fails on a difference, in whatever language it is written. The \
         Browser shows these views, and a worker's generation prompt reads \
         them: a worker reads no connection's `bidirectional` and no \
         `citedByCount`, which its prompt does not state, and is held to the \
         rest. WHAT A CASE STATES. `graph` is a knowledge graph: nodes that \
         are resources or annotations, and edges that name their two ends by \
         id. `resource` is the id of the main resource. `annotation`, where a \
         case has one, is the id of the focal annotation: the one the views \
         are read for. `views` is what is read: `connections`, `citedBy`, \
         `citedByCount` and `siblingEntityTypes`. All three lists are in a \
         stated order. THE RULE. An edge of type `annotation-of` says which \
         resource an annotation is on: its source is on its target. A CITATION \
         is an edge of type `cites` whose target is the main resource and \
         whose source is on a resource, by an `annotation-of` edge stated \
         anywhere in the graph, before it or after it. That resource cites the \
         main resource. `citedBy` has one entry for each citing resource, in \
         the order of the first citation from each: its id, and its name, \
         which is its node's label, or its id where the graph has no node for \
         it. Several citations from one resource are one entry. `citedByCount` \
         is the length of `citedBy`. A CONNECTION is any other edge whose \
         source is the main resource, whatever its type: an edge named `cites` \
         that is no citation is a connection like any other. `connections` has \
         one entry for each such edge, in the order of the edges, and two \
         edges to one node are two entries. An entry has the id of the edge's \
         target; the name and entity types of the target's node, or the id as \
         its name and no entity types where the graph has no node for it, and \
         no entity types where the node states none; and the edge's \
         `bidirectional` flag, which is false where the edge states none. \
         Every other edge is in neither list. `siblingEntityTypes` is the \
         entity types of the annotation nodes that are on the main resource, \
         but for the focal annotation: each type once, in the order the nodes \
         first state it. An annotation on another resource adds none, though \
         it cites the main resource, and neither does an annotation node no \
         `annotation-of` edge places. Add a case here before changing an \
         implementation.";
      cases =
        [
          {
            why =
              "a graph of the main resource alone has no connections, no \
               citations and no sibling entity types";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                      ] );
                  ("edges", `List []);
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge out of the main resource is a connection: the id of its \
               target, that node's label and entity types, and the edge's \
               bidirectional flag";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ( "entityTypes",
                              `List [ `String "Author"; `String "Person" ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool true);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer";
                      resource_name = "Peer";
                      entity_types = [ "Author"; "Person" ];
                      bidirectional = true;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge that states bidirectional as false is a connection that \
               is not bidirectional";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool false);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer";
                      resource_name = "Peer";
                      entity_types = [ "Author" ];
                      bidirectional = false;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge that states no bidirectional flag is a connection that \
               is not bidirectional";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer");
                            ("type", `String "link");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer";
                      resource_name = "Peer";
                      entity_types = [ "Author" ];
                      bidirectional = false;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why = "a connection to a node that states no entity types has none";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool true);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer";
                      resource_name = "Peer";
                      entity_types = [];
                      bidirectional = true;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge out of the main resource to a node the graph lacks is \
               still a connection: it is named by the id and has no entity \
               types";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-gone");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool true);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-gone";
                      resource_name = "res-gone";
                      entity_types = [];
                      bidirectional = true;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge out of the main resource whose type is named cites is a \
               connection and no citation: a citation runs into the main \
               resource, from an annotation";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer");
                            ("type", `String "cites");
                            ("bidirectional", `Bool true);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer";
                      resource_name = "Peer";
                      entity_types = [ "Author" ];
                      bidirectional = true;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge named cites that runs into the main resource from a \
               node no annotation-of edge places is no citation, and being no \
               edge out of the main resource it is no connection either";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-peer");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                            ("bidirectional", `Bool false);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge named cites from the main resource to itself is a \
               connection to itself";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                            ("bidirectional", `Bool true);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-main";
                      resource_name = "Main";
                      entity_types = [ "Paper" ];
                      bidirectional = true;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an edge between two other nodes, and one into the main \
               resource, are no connections of it";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-other");
                            ("type", `String "resource");
                            ("label", `String "Other");
                            ("entityTypes", `List [ `String "Place" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-peer");
                            ("target", `String "res-other");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool true);
                          ];
                        `Assoc
                          [
                            ("source", `String "res-other");
                            ("target", `String "res-main");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool true);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "connections are in the order of the edges, and two edges to one \
               node are two connections";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer-a");
                            ("type", `String "resource");
                            ("label", `String "Peer A");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer-b");
                            ("type", `String "resource");
                            ("label", `String "Peer B");
                            ("entityTypes", `List [ `String "Place" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer-b");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool false);
                          ];
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer-a");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool true);
                          ];
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer-b");
                            ("type", `String "describes");
                            ("bidirectional", `Bool true);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer-b";
                      resource_name = "Peer B";
                      entity_types = [ "Place" ];
                      bidirectional = false;
                    };
                    {
                      resource_id = "res-peer-a";
                      resource_name = "Peer A";
                      entity_types = [ "Author" ];
                      bidirectional = true;
                    };
                    {
                      resource_id = "res-peer-b";
                      resource_name = "Peer B";
                      entity_types = [ "Place" ];
                      bidirectional = true;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "an annotation on another resource with a cites edge to the main \
               resource makes that resource one that cites it, named by its \
               node's label; the citation is no connection, and the \
               annotation's entity types are no sibling's";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-citing");
                            ("type", `String "resource");
                            ("label", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List [ `String "Person" ]);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-citing") ]
                                  );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Person");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "SpecificResource");
                                            ("source", `String "res-main");
                                            ("purpose", `String "linking");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-citing");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by =
                  [
                    {
                      resource_id = "res-citing";
                      resource_name = "Citing Paper";
                    };
                  ];
                cited_by_count = 1;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "a citing resource the graph has no node for is named by its id";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-citing") ]
                                  );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-citing");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by =
                  [
                    { resource_id = "res-citing"; resource_name = "res-citing" };
                  ];
                cited_by_count = 1;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "several citations from one resource are one entry, and count as \
               one";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-citing");
                            ("type", `String "resource");
                            ("label", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite-1");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite-1");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-citing") ]
                                  );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite-2");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite-2");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-citing") ]
                                  );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-cite-1");
                            ("target", `String "res-citing");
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
                            ("target", `String "res-citing");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-cite-2");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by =
                  [
                    {
                      resource_id = "res-citing";
                      resource_name = "Citing Paper";
                    };
                  ];
                cited_by_count = 1;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "citing resources are in the order of the first citation from \
               each, whatever the order of the nodes, and the count is of \
               resources and not of citations";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-citing-a");
                            ("type", `String "resource");
                            ("label", `String "Citing Paper A");
                            ("entityTypes", `List [ `String "Report" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-citing-b");
                            ("type", `String "resource");
                            ("label", `String "Citing Paper B");
                            ("entityTypes", `List [ `String "Report" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-a-1");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-a-1");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc
                                      [ ("source", `String "res-citing-a") ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-b-1");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-b-1");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc
                                      [ ("source", `String "res-citing-b") ] );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-a-2");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-a-2");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc
                                      [ ("source", `String "res-citing-a") ] );
                                  ("created", `String "2020-03-04T05:06:09.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-b-1");
                            ("target", `String "res-citing-b");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-b-1");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-a-1");
                            ("target", `String "res-citing-a");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-a-1");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-a-2");
                            ("target", `String "res-citing-a");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-a-2");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by =
                  [
                    {
                      resource_id = "res-citing-b";
                      resource_name = "Citing Paper B";
                    };
                    {
                      resource_id = "res-citing-a";
                      resource_name = "Citing Paper A";
                    };
                  ];
                cited_by_count = 2;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "a cites edge stated before the annotation-of edge that places \
               its annotation is a citation all the same";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-citing");
                            ("type", `String "resource");
                            ("label", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-citing") ]
                                  );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-citing");
                            ("type", `String "annotation-of");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by =
                  [
                    {
                      resource_id = "res-citing";
                      resource_name = "Citing Paper";
                    };
                  ];
                cited_by_count = 1;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "a cites edge to another resource is no citation of the main \
               resource";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-citing");
                            ("type", `String "resource");
                            ("label", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-other");
                            ("type", `String "resource");
                            ("label", `String "Other");
                            ("entityTypes", `List [ `String "Place" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-citing") ]
                                  );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-citing");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-cite");
                            ("target", `String "res-other");
                            ("type", `String "cites");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "the entity types of the annotations on the main resource are \
               its sibling entity types: each once, in the order the nodes \
               first state it, and an annotation on it is neither a connection \
               nor a citation";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-1");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ( "entityTypes",
                              `List [ `String "Person"; `String "Place" ] );
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-1");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Person");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Place");
                                            ("purpose", `String "tagging");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-2");
                            ("type", `String "annotation");
                            ("label", `String "tagging");
                            ( "entityTypes",
                              `List [ `String "Event"; `String "Person" ] );
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-2");
                                  ("motivation", `String "tagging");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Event");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Person");
                                            ("purpose", `String "tagging");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-2");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-1");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [ "Person"; "Place"; "Event" ];
              };
          };
          {
            why =
              "the focal annotation is no sibling of itself: its entity types \
               are left out, but for one another annotation on the resource \
               carries too";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-focal");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ( "entityTypes",
                              `List [ `String "Person"; `String "Place" ] );
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-focal");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Person");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Place");
                                            ("purpose", `String "tagging");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-sibling");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ( "entityTypes",
                              `List [ `String "Place"; `String "Event" ] );
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-sibling");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Place");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Event");
                                            ("purpose", `String "tagging");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-focal");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-sibling");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = Some "ann-focal";
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [ "Place"; "Event" ];
              };
          };
          {
            why =
              "the same graph read for no focal annotation leaves no \
               annotation out";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-focal");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ( "entityTypes",
                              `List [ `String "Person"; `String "Place" ] );
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-focal");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Person");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Place");
                                            ("purpose", `String "tagging");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-sibling");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ( "entityTypes",
                              `List [ `String "Place"; `String "Event" ] );
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-sibling");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Place");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Event");
                                            ("purpose", `String "tagging");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-focal");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-sibling");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [ "Person"; "Place"; "Event" ];
              };
          };
          {
            why =
              "a focal annotation the graph has no node for leaves nothing out";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-sibling");
                            ("type", `String "annotation");
                            ("label", `String "tagging");
                            ("entityTypes", `List [ `String "Place" ]);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-sibling");
                                  ("motivation", `String "tagging");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `Assoc
                                      [
                                        ("type", `String "TextualBody");
                                        ("value", `String "Place");
                                        ("purpose", `String "tagging");
                                      ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-sibling");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = Some "ann-elsewhere";
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [ "Place" ];
              };
          };
          {
            why =
              "an annotation node that states no entity types adds none, and \
               neither does an annotation node no annotation-of edge places";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-mark");
                            ("type", `String "annotation");
                            ("label", `String "highlighting");
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-mark");
                                  ("motivation", `String "highlighting");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-loose");
                            ("type", `String "annotation");
                            ("label", `String "tagging");
                            ("entityTypes", `List [ `String "Event" ]);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-loose");
                                  ("motivation", `String "tagging");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `Assoc
                                      [
                                        ("type", `String "TextualBody");
                                        ("value", `String "Event");
                                        ("purpose", `String "tagging");
                                      ] );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-tag");
                            ("type", `String "annotation");
                            ("label", `String "tagging");
                            ("entityTypes", `List [ `String "Place" ]);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-tag");
                                  ("motivation", `String "tagging");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `Assoc
                                      [
                                        ("type", `String "TextualBody");
                                        ("value", `String "Place");
                                        ("purpose", `String "tagging");
                                      ] );
                                  ("created", `String "2020-03-04T05:06:09.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "ann-mark");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-tag");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections = [];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [ "Place" ];
              };
          };
          {
            why =
              "the entity types of the main resource, and of the resources it \
               is connected to, are no sibling entity types: only an \
               annotation's are";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool false);
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = None;
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer";
                      resource_name = "Peer";
                      entity_types = [ "Author" ];
                      bidirectional = false;
                    };
                  ];
                cited_by = [];
                cited_by_count = 0;
                sibling_entity_types = [];
              };
          };
          {
            why =
              "a graph with all three is read into all three: a peer that also \
               cites is in both lists, the citer with no node is named by its \
               id, and only the annotations on the main resource other than \
               the focal one are siblings";
            graph =
              `Assoc
                [
                  ( "nodes",
                    `List
                      [
                        `Assoc
                          [
                            ("id", `String "res-main");
                            ("type", `String "resource");
                            ("label", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "res-peer");
                            ("type", `String "resource");
                            ("label", `String "Peer");
                            ("entityTypes", `List [ `String "Author" ]);
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite-1");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List [ `String "Report" ]);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite-1");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-peer") ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "Report");
                                            ("purpose", `String "tagging");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "SpecificResource");
                                            ("source", `String "res-main");
                                            ("purpose", `String "linking");
                                          ];
                                      ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-cite-2");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List []);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-cite-2");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-unseen") ]
                                  );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-focal");
                            ("type", `String "annotation");
                            ("label", `String "linking");
                            ("entityTypes", `List [ `String "Person" ]);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-focal");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `Assoc
                                      [
                                        ("type", `String "TextualBody");
                                        ("value", `String "Person");
                                        ("purpose", `String "tagging");
                                      ] );
                                  ("created", `String "2020-03-04T05:06:09.000Z");
                                ] );
                          ];
                        `Assoc
                          [
                            ("id", `String "ann-tag");
                            ("type", `String "annotation");
                            ("label", `String "tagging");
                            ("entityTypes", `List [ `String "Place" ]);
                            ( "annotation",
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-tag");
                                  ("motivation", `String "tagging");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-main") ] );
                                  ( "body",
                                    `Assoc
                                      [
                                        ("type", `String "TextualBody");
                                        ("value", `String "Place");
                                        ("purpose", `String "tagging");
                                      ] );
                                  ("created", `String "2020-03-04T05:06:10.000Z");
                                ] );
                          ];
                      ] );
                  ( "edges",
                    `List
                      [
                        `Assoc
                          [
                            ("source", `String "res-main");
                            ("target", `String "res-peer");
                            ("type", `String "mentions");
                            ("bidirectional", `Bool true);
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-cite-1");
                            ("target", `String "res-peer");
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
                            ("target", `String "res-unseen");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-cite-2");
                            ("target", `String "res-main");
                            ("type", `String "cites");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-focal");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                        `Assoc
                          [
                            ("source", `String "ann-tag");
                            ("target", `String "res-main");
                            ("type", `String "annotation-of");
                          ];
                      ] );
                ];
            resource = "res-main";
            annotation = Some "ann-focal";
            views =
              {
                connections =
                  [
                    {
                      resource_id = "res-peer";
                      resource_name = "Peer";
                      entity_types = [ "Author" ];
                      bidirectional = true;
                    };
                  ];
                cited_by =
                  [
                    { resource_id = "res-peer"; resource_name = "Peer" };
                    { resource_id = "res-unseen"; resource_name = "res-unseen" };
                  ];
                cited_by_count = 2;
                sibling_entity_types = [ "Place" ];
              };
          };
        ];
    }
