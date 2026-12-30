open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_knowledge_graph_cases
open Definitions_examples
module Graph = Definitions_schemas.Knowledge_graph

(* The cases at the bounds. Each thing's id is its kind and its place, so a
   case says which it has by their places. *)

let many count make = List.init count make
let text s = `String s
let resource_id at = Printf.sprintf "res-%03d" at
let annotation_id at = Printf.sprintf "ann-%03d" at

let described id =
  `Assoc
    [
      ("@context", text "https://schema.org/");
      ("@id", text id);
      ("name", text id);
      ("representations", `List []);
    ]

let connected id = { resource = described id; bidirectional = false }
let unconnected : further_value = { connections = []; referenced_by = [] }

let annotation ~on motivation id =
  `Assoc
    [
      ("@context", text "http://www.w3.org/ns/anno.jsonld");
      ("type", text "Annotation");
      ("id", text id);
      ("motivation", text motivation);
      ("target", text on);
      ("created", text "2020-03-04T05:06:07.000Z");
    ]

let highlight = annotation ~on:"res-main" "highlighting"
let citation ~on = annotation ~on "linking"

let resource_node id =
  `Assoc
    [
      ("id", text id);
      ("type", text "resource");
      ("label", text id);
      ("entityTypes", `List []);
    ]

let annotation_node motivation ~on id =
  `Assoc
    [
      ("id", text id);
      ("type", text "annotation");
      ("label", text motivation);
      ("entityTypes", `List []);
      ("annotation", annotation ~on motivation id);
    ]

let edge type_ source target =
  [ ("source", text source); ("target", text target); ("type", text type_) ]

(* The edge of a connection, which says whether it goes both ways. *)
let link source target =
  `Assoc (edge "link" source target @ [ ("bidirectional", `Bool false) ])

let on_it id = `Assoc (edge "annotation-of" id "res-main")

let cites ~on id =
  [ `Assoc (edge "annotation-of" id on); `Assoc (edge "cites" id "res-main") ]

let bounded ?depth ?(connections = []) ?(referenced_by = []) ?(annotations = [])
    ?(further : (string * further_value) list option) ?(truncated = false)
    ~nodes ~edges why =
  Answers
    {
      why;
      resource = "res-main";
      depth;
      graph =
        {
          resource = [ Some (described "res-main") ];
          connections;
          referenced_by;
          annotations;
          further;
        };
      views = [];
      applied = false;
      waited = 0;
      knowledge_graph =
        `Assoc
          ([
             ("nodes", `List (resource_node "res-main" :: nodes));
             ("edges", `List edges);
           ]
          @ if truncated then [ ("truncated", `Bool true) ] else []);
    }

(* Resources that each link to every other, as the store answers them. *)
let all_linked ids : (string * further_value) list =
  List.map
    (fun id ->
      ( id,
        {
          unconnected with
          connections =
            List.map connected (List.filter (fun other -> other <> id) ids);
        } ))
    ids

let links_among ids =
  List.concat_map
    (fun id ->
      List.filter_map
        (fun other -> if other = id then None else Some (link id other))
        ids)
    ids

let first count items = List.filteri (fun at _ -> at < count) items

let at_the_bounds =
  let highlighted = annotation_node "highlighting" ~on:"res-main" in
  let cited_from on = annotation_node "linking" ~on in
  let room = Graph.most_nodes - 1 in
  let annotations count = many count annotation_id in
  let resources count = many count resource_id in
  [
    (let on = annotations room in
     bounded
       "a graph of exactly the most nodes is not truncated: the resource and \
        each annotation on it"
       ~annotations:(List.map highlight on) ~nodes:(List.map highlighted on)
       ~edges:(List.map on_it on));
    (let on = annotations room in
     bounded
       "one annotation more than there is room for is left out, the last the \
        store gives, and the graph is truncated"
       ~annotations:(List.map highlight (annotations (room + 1)))
       ~nodes:(List.map highlighted on) ~edges:(List.map on_it on)
       ~truncated:true);
    (let taken = resources room in
     bounded
       "connections are taken first: where they leave no room, the last of \
        them, the citation and the annotation on the resource are left out"
       ~connections:(List.map connected (resources (room + 1)))
       ~referenced_by:[ citation ~on:"res-citing" "ann-citing" ]
       ~annotations:[ highlight "ann-on" ]
       ~nodes:(List.map resource_node taken)
       ~edges:(List.map (link "res-main") taken)
       ~truncated:true);
    (* The citing resource is a node, so the citations from it leave one place
       when they are two fewer than there is room for. *)
    (let cited = annotations (room - 2) in
     let last = "ann-last" in
     bounded
       "a citation is taken whole or not at all: with room for one node, a \
        citation from a resource the graph has not is left out, both its nodes \
        and both its edges, and the next, from a resource it has, is taken"
       ~referenced_by:
         (List.map (citation ~on:"res-citing") cited
         @ [
             citation ~on:"res-other" "ann-other";
             citation ~on:"res-citing" last;
           ])
       ~nodes:
         (resource_node "res-citing"
         :: List.map (cited_from "res-citing") (cited @ [ last ]))
       ~edges:(List.concat_map (cites ~on:"res-citing") (cited @ [ last ]))
       ~truncated:true);
    (let on = annotations (room - 1) in
     bounded
       "a graph with no room for a node takes a link between two it has, and \
        leaves out one to a resource it has not, which is asked nothing"
       ~depth:2
       ~connections:[ connected "res-near" ]
       ~annotations:(List.map highlight on)
       ~further:
         [
           ( "res-near",
             {
               unconnected with
               connections = [ connected "res-far"; connected "res-main" ];
             } );
         ]
       ~nodes:(resource_node "res-near" :: List.map highlighted on)
       ~edges:
         ((link "res-main" "res-near" :: List.map on_it on)
         @ [ link "res-near" "res-main" ])
       ~truncated:true);
    (* 31 resources that each link to the 30 others are 930 edges, and the
       links to them and to as many more as make up the rest are 70. *)
    (let ids = resources 31 in
     let others =
       many
         (Graph.most_edges - (31 * 31))
         (fun at -> Printf.sprintf "res-other-%02d" at)
     in
     let near = ids @ others in
     let further = all_linked ids in
     let further =
       List.map
         (fun (id, (answers : further_value)) ->
           if id = resource_id 30 then
             ( id,
               {
                 answers with
                 referenced_by =
                   [ citation ~on:(resource_id 0) "ann-found-again" ];
               } )
           else (id, answers))
         further
     in
     bounded
       "a graph of exactly the most edges is not truncated, and a link found \
        again, which it has, is not left out for want of room"
       ~depth:2 ~connections:(List.map connected near)
       ~further:(further @ List.map (fun id -> (id, unconnected)) others)
       ~nodes:(List.map resource_node near)
       ~edges:(List.map (link "res-main") near @ links_among ids));
    (let ids = resources 33 in
     bounded
       "links are taken until there is no room for an edge, in the order they \
        are found: the rest are left out, and so is a resource one of them \
        would have added, which is asked nothing"
       ~depth:2 ~connections:(List.map connected ids)
       ~further:
         (List.map
            (fun (id, (answers : further_value)) ->
              if id = resource_id 32 then
                ( id,
                  {
                    answers with
                    connections = connected "res-far" :: answers.connections;
                  } )
              else (id, answers))
            (all_linked ids))
       ~nodes:(List.map resource_node ids)
       ~edges:
         (List.map (link "res-main") ids
         @ first (Graph.most_edges - List.length ids) (links_among ids))
       ~truncated:true);
    (let ids = resources (Graph.most_resources_further_out + 10) in
     bounded
       "the bound of resource nodes is of the links beyond the first: the \
        first link out takes more, and then no further one is taken, while a \
        link between two the graph has is"
       ~depth:2 ~connections:(List.map connected ids)
       ~further:
         (List.map
            (fun id ->
              ( id,
                if id = resource_id 0 then
                  {
                    connections =
                      [ connected "res-far"; connected (resource_id 1) ];
                    referenced_by = [ citation ~on:"res-citing" "ann-citing" ];
                  }
                else unconnected ))
            ids)
       ~nodes:(List.map resource_node ids)
       ~edges:
         (List.map (link "res-main") ids
         @ [ link (resource_id 0) (resource_id 1) ])
       ~truncated:true);
  ]

let v =
  Author.table "librarian" "knowledge-graph-cases" ~stamp
    {
      comment =
        "The knowledge graph a Librarian builds for one resource, as every \
         implementation of the Librarian must build it: what the graph store \
         and the views answer, and the graph of nodes and edges that follows, \
         or the failure. Every Librarian runs every case and fails on a \
         difference, in whatever language it is written. WHAT A CASE STATES. \
         `resource` is the id of the resource asked for. `depth` is how many \
         links out from it the graph is built, 1 to 3, and is 1 where a case \
         states none. `graph` is what the graph store answers. Its `resource` \
         lists what it answers each time it is asked for the resource, in \
         order: the resource's description, or null where it does not hold the \
         resource yet. The store is asked exactly as many times as the list is \
         long. Its `connections` are the resource's connections, in the order \
         the store gives them: each has the `resource` at its other end, and a \
         `bidirectional` flag. A connection's edge is of type `link`. Its \
         `referencedBy` are the annotations that refer to the resource, and \
         its `annotations` are the annotations on the resource, each list in \
         the order the store gives it. Its `further`, which only a case of a \
         depth of 2 or 3 may state, is what the store answers of each resource \
         beyond the one asked for, by that resource's id: its `connections`, \
         stated as the resource's own are, and its `referencedBy`, the \
         annotations that refer to it. A resource stated there must be asked \
         for its connections and for what refers to it, once each, and a \
         resource that is not stated there must be asked for neither: a runner \
         fails a build that does otherwise. No resource but the one asked for \
         is asked for its description or for the annotations on it. `views` is \
         the resource views that exist, by resource id: a resource with no \
         entry has no view. A view's `annotations` are not read: only its \
         `resource` and its `lastSequence` are. `applied` says whether the \
         Weaver's applied signal for the resource, at the sequence its view \
         states, has arrived: when it has, the wait for it ends at once. \
         `knowledgeGraph` is the graph built, its nodes and its edges in \
         order. `fails` stands in its place where nothing is built: `unknown` \
         where neither the graph store nor the views hold the resource, and \
         `behind` where the views hold it and the graph store never comes to. \
         `waited` is how many milliseconds passed in waiting before the \
         answer. THE RULE, OF WAITING. The store is asked for the resource. If \
         it holds it, nothing waits. If it does not and the resource has no \
         view, the resource is unknown: nothing waits and the store is not \
         asked again. If the resource has a view, the store is behind it. The \
         applied signal is waited for, for at most 500 milliseconds. If the \
         signal arrives, the store is asked again. If the store still does not \
         hold the resource, or the signal did not arrive, the store is asked \
         after 25 more milliseconds, then after 50 more, 100 more and 200 \
         more, and the first answer that holds the resource ends the waiting. \
         After the last of them the build fails as `behind`. THE RULE, OF THE \
         GRAPH. The first node is the resource: its id, its name as `label`, \
         and its entity types, which are none where its description states \
         none. Then each connection, in order: the resource at its other end \
         is a node, named and typed by the description the connection carries, \
         and an edge runs from the resource asked for to it. The edge's `type` \
         is `link`, and the edge carries the connection's `bidirectional` \
         flag. Then each annotation that refers to the resource, in order. Its \
         citing resource is the resource its target names, whether the target \
         is an object with a `source` or a bare id. An annotation whose citing \
         resource is the resource asked for is left out, and so is one already \
         in the graph. Otherwise the citing resource is a node, named and \
         typed by its view's resource, or named by its id and with no entity \
         types where it has no view; then the annotation is a node; then an \
         `annotation-of` edge runs from the annotation to its citing resource \
         and a `cites` edge from the annotation to the resource asked for. \
         Then each annotation on the resource, in order, unless it is already \
         in the graph: the annotation is a node, and an `annotation-of` edge \
         runs from it to the resource asked for. An annotation's node has the \
         annotation's id, its motivation as `label`, the entity types its \
         tagging bodies state, and the whole annotation. A thing is a node \
         once: a resource or an annotation already in the graph is not added \
         again, and keeps the name it was first given. Each connection has its \
         edge all the same. THE RULE, OF DEPTH. All of that is the graph one \
         link out, a depth of 1, and it comes first in the graph whatever the \
         depth. Each further link out starts from the resources the step \
         before it added to the graph, in the order they were added; the \
         second link out starts from the resource nodes of the graph one link \
         out, but for the resource asked for. Each of them is asked for its \
         connections and then for the annotations that refer to it. Each \
         connection, in order: the resource at its other end is a node, named \
         and typed by the description the connection carries, unless it is in \
         the graph already; and a `link` edge runs to it from the resource \
         that was asked, with the connection's `bidirectional` flag. Then each \
         annotation that refers to the resource that was asked, in order: one \
         whose citing resource is that same resource is left out; otherwise \
         its citing resource is a node, named and typed by its view's \
         resource, or named by its id and with no entity types where it has no \
         view, unless it is in the graph already; and a `link` edge runs from \
         the citing resource to the resource that was asked, with no \
         `bidirectional` flag. The annotation is not a node: only the resource \
         asked for has annotations as nodes. A `link` edge found beyond the \
         first link out is left out where the graph already has a `link` edge \
         from the same resource to the same resource, and where it has the \
         `link` edge the other way with a `bidirectional` flag that is true. \
         So a resource is asked once, and the resource asked for is never \
         asked again; a link found twice is one edge, the first found; and two \
         resources that each link to the other have an edge each way, unless \
         the first found says it goes both ways. Nothing waits for a resource \
         further out. THE BOUNDS. A graph holds at most as many nodes, and at \
         most as many edges, as KnowledgeGraph's schema allows (`maxItems`). \
         It takes each thing in the order above, whole or not at all. A \
         connection is its edge, and the node of the resource at its other \
         end. A citation is its annotation's node, its two edges, and its \
         citing resource's node. An annotation on the resource is its node and \
         its edge. A link further out is its edge, and the node of the \
         resource it reached. A node the graph has already takes no room. A \
         thing there is no room for, of nodes or of edges, is left out, and \
         the next is taken where there is room for it. From the second link \
         out on there is a third bound: a graph that holds 200 resource nodes \
         or more takes no further one, and a link to or from a resource it \
         does not take is left out. A resource that is left out is asked \
         nothing, and its view is not read. A graph that left anything out for \
         want of room states `truncated` as true, and no other graph states \
         it: what the graph has already, and what the rules above leave out, \
         is not left out for want of room. The cases at the bounds, which are \
         the last ones, are written by the functions above the table. Add a \
         case here before changing an implementation.";
      cases =
        [
          Answers
            {
              why =
                "a resource with no connections, no citations and no \
                 annotations is a graph of one node: its id, its name and its \
                 entity types";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "a resource whose description states no entity types has none";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ("edges", `List []);
                  ];
            };
          Answers
            {
              why =
                "a connection is a node for the resource at its other end, \
                 named and typed by the description the connection carries, \
                 and an edge to it of the connection's relationship type";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer");
                              ("name", `String "Peer");
                              ("entityTypes", `List [ `String "Author" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why = "a connection that goes both ways says so on its edge";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer");
                              ("name", `String "Peer");
                              ("entityTypes", `List [ `String "Author" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = true;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("bidirectional", `Bool true);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a connection with no relationship type is an edge of type \
                 link, and a resource at its other end whose description \
                 states no entity types has none";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer");
                              ("name", `String "Peer");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("entityTypes", `List []);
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
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "connections to several resources are nodes and edges in the \
                 order the store gives them, and two connections to one \
                 resource are one node and two edges";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer-b");
                              ("name", `String "Peer B");
                              ("entityTypes", `List [ `String "Place" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = false;
                      };
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer-a");
                              ("name", `String "Peer A");
                              ("entityTypes", `List [ `String "Author" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = true;
                      };
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer-b");
                              ("name", `String "Peer B");
                              ("entityTypes", `List [ `String "Place" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-peer-b");
                              ("type", `String "resource");
                              ("label", `String "Peer B");
                              ("entityTypes", `List [ `String "Place" ]);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-peer-a");
                              ("type", `String "resource");
                              ("label", `String "Peer A");
                              ("entityTypes", `List [ `String "Author" ]);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-peer-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-peer-a");
                              ("type", `String "link");
                              ("bidirectional", `Bool true);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-peer-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a connection from the resource to itself adds no second node, \
                 and has its edge";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-main");
                              ("name", `String "Main");
                              ("entityTypes", `List [ `String "Paper" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = true;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("type", `String "link");
                              ("bidirectional", `Bool true);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "an annotation that refers to the resource is a citation: its \
                 citing resource is a node, named and typed by that resource's \
                 view; the annotation is a node, labelled by its motivation, \
                 typed by its tagging bodies and holding the whole annotation; \
                 and two edges run from the annotation, annotation-of to its \
                 citing resource and cites to the resource asked for";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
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
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-citing",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-citing");
                            ("name", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-citing";
                          annotations = [];
                          version = 2;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 2;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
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
                                              ( "type",
                                                `String "SpecificResource" );
                                              ("source", `String "res-main");
                                              ("purpose", `String "linking");
                                            ];
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
            };
          Answers
            {
              why =
                "a citing resource that has no view is still a node: it is \
                 named by its id and has no entity types";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("label", `String "res-citing");
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-main");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
            };
          Answers
            {
              why =
                "a citing resource whose view states no entity types has none, \
                 and a citing annotation with no body has none either";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-citing",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-citing");
                            ("name", `String "Citing Paper");
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-citing";
                          annotations = [];
                          version = 2;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 2;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
            };
          Answers
            {
              why =
                "an annotation whose target is a bare id, being on the whole \
                 of its resource, cites from that resource";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `String "res-citing");
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-citing",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-citing");
                            ("name", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-citing";
                          annotations = [];
                          version = 2;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 2;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                                    ("target", `String "res-citing");
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-main");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
            };
          Answers
            {
              why =
                "several citations from one resource are one node for that \
                 resource, and a node and two edges for each annotation";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite-1");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite-2");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:08.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-citing",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-citing");
                            ("name", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-citing";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:08.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:08.000Z" );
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
            };
          Answers
            {
              why =
                "citations from two resources are in the order the store gives \
                 the annotations: a citing resource's node comes just before \
                 the first of its annotations, and a later annotation of the \
                 same resource adds only its own node";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-a-1");
                          ("motivation", `String "linking");
                          ( "target",
                            `Assoc [ ("source", `String "res-citing-a") ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-b-1");
                          ("motivation", `String "linking");
                          ( "target",
                            `Assoc [ ("source", `String "res-citing-b") ] );
                          ("created", `String "2020-03-04T05:06:08.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-a-2");
                          ("motivation", `String "linking");
                          ( "target",
                            `Assoc [ ("source", `String "res-citing-a") ] );
                          ("created", `String "2020-03-04T05:06:09.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-citing-a",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-citing-a");
                            ("name", `String "Citing Paper A");
                            ("entityTypes", `List [ `String "Report" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-citing-a";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:09.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                                        [ ("source", `String "res-citing-a") ]
                                    );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "res-citing-b");
                              ("type", `String "resource");
                              ("label", `String "res-citing-b");
                              ("entityTypes", `List []);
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
                                        [ ("source", `String "res-citing-b") ]
                                    );
                                    ( "created",
                                      `String "2020-03-04T05:06:08.000Z" );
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
                                        [ ("source", `String "res-citing-a") ]
                                    );
                                    ( "created",
                                      `String "2020-03-04T05:06:09.000Z" );
                                  ] );
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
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
            };
          Answers
            {
              why =
                "an annotation on the resource that refers to the resource \
                 itself is no citation: it is left out";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-self");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "an annotation on the resource that refers to the resource \
                 itself, which the store answers both as one that refers to it \
                 and as one on it, is in the graph as an annotation on the \
                 resource and has no cites edge";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-self");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-self");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "ann-self");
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
                                    ("id", `String "ann-self");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-main");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ] );
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "ann-self");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a citing annotation that the store also answers as one on the \
                 resource is in the graph once, as the citation: it gets no \
                 second node and no edge as an annotation on the resource";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-mark");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ("created", `String "2020-03-04T05:06:08.000Z");
                        ];
                    ];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("label", `String "res-citing");
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "ann-mark");
                              ("type", `String "annotation");
                              ("label", `String "highlighting");
                              ("entityTypes", `List []);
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
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "created",
                                      `String "2020-03-04T05:06:08.000Z" );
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
                          `Assoc
                            [
                              ("source", `String "ann-mark");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a citing annotation the store answers twice is a citation once";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("label", `String "res-citing");
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
            };
          Answers
            {
              why =
                "a citing resource that is also connected to the resource is \
                 one node, which keeps the name and entity types its \
                 connection gave it, and both the connection's edge and the \
                 citation's two run to it";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer");
                              ("name", `String "Peer");
                              ("entityTypes", `List [ `String "Author" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = true;
                      };
                    ];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-peer") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-peer",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-peer");
                            ("name", `String "Peer, renamed since");
                            ( "entityTypes",
                              `List [ `String "Author"; `String "Editor" ] );
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-peer";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                                      `Assoc [ ("source", `String "res-peer") ]
                                    );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
                              ("type", `String "link");
                              ("bidirectional", `Bool true);
                            ];
                          `Assoc
                            [
                              ("source", `String "ann-cite");
                              ("target", `String "res-peer");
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
            };
          Answers
            {
              why =
                "each annotation on the resource is a node, in the store's \
                 order, with an annotation-of edge to the resource: labelled \
                 by its motivation, holding the whole annotation, and typed by \
                 its tagging bodies alone, so a body that links or comments \
                 states no entity type and an annotation with no body has none";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-link");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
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
                                `Assoc
                                  [
                                    ("type", `String "SpecificResource");
                                    ("source", `String "res-other");
                                    ("purpose", `String "linking");
                                  ];
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-tag");
                          ("motivation", `String "tagging");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "TextualBody");
                                ("value", `String "Event");
                                ("purpose", `String "tagging");
                              ] );
                          ("created", `String "2020-03-04T05:06:08.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-note");
                          ("motivation", `String "commenting");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "TextualBody");
                                ("value", `String "Check this date.");
                                ("purpose", `String "commenting");
                              ] );
                          ("created", `String "2020-03-04T05:06:09.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-mark");
                          ("motivation", `String "highlighting");
                          ("target", `String "res-main");
                          ("created", `String "2020-03-04T05:06:10.000Z");
                        ];
                    ];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "ann-link");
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
                                    ("id", `String "ann-link");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-main") ]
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
                                              ("type", `String "TextualBody");
                                              ("value", `String "Place");
                                              ("purpose", `String "tagging");
                                            ];
                                          `Assoc
                                            [
                                              ( "type",
                                                `String "SpecificResource" );
                                              ("source", `String "res-other");
                                              ("purpose", `String "linking");
                                            ];
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "ann-tag");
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
                                    ("id", `String "ann-tag");
                                    ("motivation", `String "tagging");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Event");
                                          ("purpose", `String "tagging");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:08.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "ann-note");
                              ("type", `String "annotation");
                              ("label", `String "commenting");
                              ("entityTypes", `List []);
                              ( "annotation",
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-note");
                                    ("motivation", `String "commenting");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Check this date.");
                                          ("purpose", `String "commenting");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:09.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "ann-mark");
                              ("type", `String "annotation");
                              ("label", `String "highlighting");
                              ("entityTypes", `List []);
                              ( "annotation",
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-mark");
                                    ("motivation", `String "highlighting");
                                    ("target", `String "res-main");
                                    ( "created",
                                      `String "2020-03-04T05:06:10.000Z" );
                                  ] );
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "ann-link");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                          `Assoc
                            [
                              ("source", `String "ann-tag");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                          `Assoc
                            [
                              ("source", `String "ann-note");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                          `Assoc
                            [
                              ("source", `String "ann-mark");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "an annotation on the resource that the store answers twice is \
                 a node once";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-mark");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-mark");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("entityTypes", `List []);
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
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a resource with all three has them in one order: itself, then \
                 its connections, then its citations, then the annotations on \
                 it";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer");
                              ("name", `String "Peer");
                              ("entityTypes", `List [ `String "Author" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = true;
                      };
                    ];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite-1");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite-2");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-unseen") ]);
                          ("created", `String "2020-03-04T05:06:08.000Z");
                        ];
                    ];
                  annotations =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-tag");
                          ("motivation", `String "tagging");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "TextualBody");
                                ("value", `String "Person");
                                ("purpose", `String "tagging");
                              ] );
                          ("created", `String "2020-03-04T05:06:09.000Z");
                        ];
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-mark");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-main") ]);
                          ("created", `String "2020-03-04T05:06:10.000Z");
                        ];
                    ];
                  further = None;
                };
              views =
                [
                  ( "res-citing",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-citing");
                            ("name", `String "Citing Paper");
                            ("entityTypes", `List [ `String "Report" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-citing";
                          annotations = [];
                          version = 2;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 2;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "res-unseen");
                              ("type", `String "resource");
                              ("label", `String "res-unseen");
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-unseen") ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:08.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "ann-tag");
                              ("type", `String "annotation");
                              ("label", `String "tagging");
                              ("entityTypes", `List [ `String "Person" ]);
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
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                          ("purpose", `String "tagging");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:09.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "ann-mark");
                              ("type", `String "annotation");
                              ("label", `String "highlighting");
                              ("entityTypes", `List []);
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
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "created",
                                      `String "2020-03-04T05:06:10.000Z" );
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
                              ("type", `String "link");
                              ("bidirectional", `Bool true);
                            ];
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
                              ("source", `String "ann-tag");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                          `Assoc
                            [
                              ("source", `String "ann-mark");
                              ("target", `String "res-main");
                              ("type", `String "annotation-of");
                            ];
                        ] );
                  ];
            };
          Fails
            {
              why =
                "a resource that neither the graph store nor the views hold is \
                 unknown: nothing waits, and the store is asked once";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource = [ None ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              fails = Unknown;
            };
          Answers
            {
              why =
                "a resource the views hold, absent from the graph store at \
                 first, is built once the applied signal has arrived and the \
                 store holds it: the store is asked twice, and nothing more is \
                 waited for";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = true;
              waited = 0;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "the node of a resource the store came to hold late is named \
                 by the store's description of it, and not by its view's";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main, renamed since");
                            ( "entityTypes",
                              `List [ `String "Paper"; `String "Draft" ] );
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 4;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 4;
                    } );
                ];
              applied = true;
              waited = 0;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "where the applied signal has arrived and the store still does \
                 not hold the resource, the store is asked again after 25 \
                 milliseconds";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = true;
              waited = 25;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "where the applied signal has arrived, the store is asked up \
                 to six times: a resource it holds only at the sixth is built, \
                 after 25, 50, 100 and 200 milliseconds";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      None;
                      None;
                      None;
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = true;
              waited = 375;
              knowledge_graph =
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
            };
          Fails
            {
              why =
                "where the applied signal has arrived and the store never \
                 holds the resource, the build fails as behind after the sixth \
                 ask, and not as unknown";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource = [ None; None; None; None; None; None ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = true;
              waited = 375;
              fails = Behind;
            };
          Answers
            {
              why =
                "where the applied signal does not arrive, it is waited for \
                 for 500 milliseconds, and the store is asked again 25 \
                 milliseconds after that: it is not asked when the wait ends";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 525;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "a resource the store holds at the third ask, with no applied \
                 signal, is built after 500, 25 and 50 milliseconds";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 575;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "a resource the store holds at the fourth ask, with no applied \
                 signal, is built after 500, 25, 50 and 100 milliseconds";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      None;
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 675;
              knowledge_graph =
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
            };
          Answers
            {
              why =
                "with no applied signal the store is asked up to five times: a \
                 resource it holds only at the fifth is built, after 500, 25, \
                 50, 100 and 200 milliseconds, with what the store then \
                 answers of it";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource =
                    [
                      None;
                      None;
                      None;
                      None;
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-peer");
                              ("name", `String "Peer");
                              ("entityTypes", `List [ `String "Author" ]);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("mediaType", `String "text/markdown");
                                        A_file.checksum 'd';
                                        ("rel", `String "display");
                                      ];
                                  ] );
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 875;
              knowledge_graph =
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
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Fails
            {
              why =
                "a resource the views hold and the graph store never comes to \
                 hold, with no applied signal, fails as behind after 875 \
                 milliseconds and five asks, and not as unknown";
              resource = "res-main";
              depth = None;
              graph =
                {
                  resource = [ None; None; None; None; None ];
                  connections = [];
                  referenced_by = [];
                  annotations = [];
                  further = None;
                };
              views =
                [
                  ( "res-main",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-main");
                            ("name", `String "Main");
                            ("entityTypes", `List [ `String "Paper" ]);
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/markdown");
                                      A_file.checksum 'd';
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ];
                      annotations =
                        {
                          resource_id = "res-main";
                          annotations = [];
                          version = 3;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 875;
              fails = Behind;
            };
          Answers
            {
              why =
                "at a depth of 1 the graph is the resource, what it links to \
                 and what cites it, and none of those is asked anything";
              resource = "res-main";
              depth = Some 1;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further = None;
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-citing");
                              ("type", `String "resource");
                              ("label", `String "res-citing");
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-main");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ] );
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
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
            };
          Answers
            {
              why =
                "at a depth of 2 the graph reaches what a resource the \
                 resource links to links to: that resource is a node, named \
                 and typed by the description its connection carries, with a \
                 link edge to it from the resource that links to it, and it is \
                 asked nothing itself";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-c");
                                        ("name", `String "C");
                                        ( "entityTypes",
                                          `List [ `String "Author" ] );
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-c");
                              ("type", `String "resource");
                              ("label", `String "C");
                              ("entityTypes", `List [ `String "Author" ]);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-b");
                              ("target", `String "res-c");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "at a depth of 2 the graph reaches what cites a resource the \
                 resource links to: the citing resource is a node, named and \
                 typed by its view, with a link edge from it that states no \
                 bidirectional flag, and the citing annotation is no node";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections = [];
                            referenced_by =
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-d-b");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-d") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-b");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ];
                              ];
                          } );
                      ];
                };
              views =
                [
                  ( "res-d",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-d");
                            ("name", `String "D");
                            ("entityTypes", `List [ `String "Report" ]);
                            ("representations", `List []);
                          ];
                      annotations =
                        {
                          resource_id = "res-d";
                          annotations = [];
                          version = 2;
                          updated_at = "2020-03-04T05:06:07.000Z";
                        };
                      last_sequence = 2;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-d");
                              ("type", `String "resource");
                              ("label", `String "D");
                              ("entityTypes", `List [ `String "Report" ]);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-d");
                              ("target", `String "res-b");
                              ("type", `String "link");
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "at a depth of 2 the graph reaches what a resource that cites \
                 the resource links to";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-citing",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-e");
                                        ("name", `String "E");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("label", `String "res-citing");
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-main");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ] );
                            ];
                          `Assoc
                            [
                              ("id", `String "res-e");
                              ("type", `String "resource");
                              ("label", `String "E");
                              ("entityTypes", `List []);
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
                          `Assoc
                            [
                              ("source", `String "res-citing");
                              ("target", `String "res-e");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a link back to the resource asked for adds no node and has \
                 its edge: a resource that cites the resource links to it, and \
                 the link edge from it is beside the citation's two";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections = [];
                  referenced_by =
                    [
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-cite");
                          ("motivation", `String "linking");
                          ("target", `Assoc [ ("source", `String "res-citing") ]);
                          ( "body",
                            `Assoc
                              [
                                ("type", `String "SpecificResource");
                                ("source", `String "res-main");
                                ("purpose", `String "linking");
                              ] );
                          ("created", `String "2020-03-04T05:06:07.000Z");
                        ];
                    ];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-citing",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-main");
                                        ("name", `String "Main");
                                        ( "entityTypes",
                                          `List [ `String "Paper" ] );
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("label", `String "res-citing");
                              ("entityTypes", `List []);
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
                                      `Assoc
                                        [ ("source", `String "res-citing") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-main");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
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
                          `Assoc
                            [
                              ("source", `String "res-citing");
                              ("target", `String "res-main");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a link that goes both ways is one edge: found again from its \
                 other end, as a connection back and as what cites that end, \
                 it adds no edge";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = true;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-main");
                                        ("name", `String "Main");
                                        ( "entityTypes",
                                          `List [ `String "Paper" ] );
                                        ("representations", `List []);
                                      ];
                                  bidirectional = true;
                                };
                              ];
                            referenced_by =
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-main-b");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-b");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ];
                              ];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool true);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "beyond the first link out a link found twice is one edge: two \
                 connections to one resource, and the link that reached a \
                 resource found again as what cites it";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-c");
                                        ("name", `String "C");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-c");
                                        ("name", `String "C");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by =
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-main-b");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-main") ]
                                    );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-b");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ];
                              ];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-c");
                              ("type", `String "resource");
                              ("label", `String "C");
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-b");
                              ("target", `String "res-c");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a resource reached by two ways is one node, which keeps the \
                 name and entity types it was first given, and each way has \
                 its edge";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-c");
                              ("name", `String "C");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-d");
                                        ("name", `String "D");
                                        ( "entityTypes",
                                          `List [ `String "Place" ] );
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                        ( "res-c",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-d");
                                        ("name", `String "D, renamed since");
                                        ( "entityTypes",
                                          `List
                                            [ `String "Place"; `String "Town" ]
                                        );
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-c");
                              ("type", `String "resource");
                              ("label", `String "C");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-d");
                              ("type", `String "resource");
                              ("label", `String "D");
                              ("entityTypes", `List [ `String "Place" ]);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-c");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-b");
                              ("target", `String "res-d");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-c");
                              ("target", `String "res-d");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "the annotations on a resource further out are not nodes: the \
                 store is not asked for them and its view's are not read, and \
                 one of them that refers to the resource it is on is no link";
              resource = "res-main";
              depth = Some 2;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections = [];
                            referenced_by =
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-b-self");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-b") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-b");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ];
                              ];
                          } );
                      ];
                };
              views =
                [
                  ( "res-b",
                    {
                      resource =
                        `Assoc
                          [
                            ("@context", `String "https://schema.org/");
                            ("@id", `String "res-b");
                            ("name", `String "B");
                            ("representations", `List []);
                          ];
                      annotations =
                        {
                          resource_id = "res-b";
                          annotations =
                            [
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-b-self");
                                  ("motivation", `String "linking");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-b") ] );
                                  ( "body",
                                    `Assoc
                                      [
                                        ("type", `String "SpecificResource");
                                        ("source", `String "res-b");
                                        ("purpose", `String "linking");
                                      ] );
                                  ("created", `String "2020-03-04T05:06:07.000Z");
                                ];
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `String "ann-b-mark");
                                  ("motivation", `String "highlighting");
                                  ( "target",
                                    `Assoc [ ("source", `String "res-b") ] );
                                  ("created", `String "2020-03-04T05:06:08.000Z");
                                ];
                            ];
                          version = 3;
                          updated_at = "2020-03-04T05:06:08.000Z";
                        };
                      last_sequence = 3;
                    } );
                ];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "at a depth of 3 the graph reaches three links out, and a \
                 resource three links out is asked nothing";
              resource = "res-main";
              depth = Some 3;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-c");
                                        ("name", `String "C");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                        ( "res-c",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-d");
                                        ("name", `String "D");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-c");
                              ("type", `String "resource");
                              ("label", `String "C");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-d");
                              ("type", `String "resource");
                              ("label", `String "D");
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-b");
                              ("target", `String "res-c");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-c");
                              ("target", `String "res-d");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "nodes and edges beyond the first link out follow it a link at \
                 a time, the nearest first: each resource is asked in the \
                 order it was added, and its connections come before what \
                 cites it";
              resource = "res-main";
              depth = Some 3;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-c");
                              ("name", `String "C");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-d");
                                        ("name", `String "D");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by =
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-g-b");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-g") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-b");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ];
                              ];
                          } );
                        ( "res-c",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-e");
                                        ("name", `String "E");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                        ( "res-d",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-f");
                                        ("name", `String "F");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                        ("res-g", { connections = []; referenced_by = [] });
                        ("res-e", { connections = []; referenced_by = [] });
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-c");
                              ("type", `String "resource");
                              ("label", `String "C");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-d");
                              ("type", `String "resource");
                              ("label", `String "D");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-g");
                              ("type", `String "resource");
                              ("label", `String "res-g");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-e");
                              ("type", `String "resource");
                              ("label", `String "E");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-f");
                              ("type", `String "resource");
                              ("label", `String "F");
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-c");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-b");
                              ("target", `String "res-d");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-g");
                              ("target", `String "res-b");
                              ("type", `String "link");
                            ];
                          `Assoc
                            [
                              ("source", `String "res-c");
                              ("target", `String "res-e");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-d");
                              ("target", `String "res-f");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "two resources that each link to the other, where neither \
                 connection says it goes both ways, have an edge each way";
              resource = "res-main";
              depth = Some 3;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-c");
                                        ("name", `String "C");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                        ( "res-c",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-b");
                                        ("name", `String "B");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-c");
                              ("type", `String "resource");
                              ("label", `String "C");
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-b");
                              ("target", `String "res-c");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-c");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                        ] );
                  ];
            };
          Answers
            {
              why =
                "a link found first as what cites a resource, and again as the \
                 citing resource's own connection, is one edge, the first \
                 found, and states no bidirectional flag";
              resource = "res-main";
              depth = Some 3;
              graph =
                {
                  resource =
                    [
                      Some
                        (`Assoc
                           [
                             ("@context", `String "https://schema.org/");
                             ("@id", `String "res-main");
                             ("name", `String "Main");
                             ("entityTypes", `List [ `String "Paper" ]);
                             ( "representations",
                               `List
                                 [
                                   `Assoc
                                     [
                                       ("mediaType", `String "text/markdown");
                                       A_file.checksum 'd';
                                       ("rel", `String "display");
                                     ];
                                 ] );
                           ]);
                    ];
                  connections =
                    [
                      {
                        resource =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-b");
                              ("name", `String "B");
                              ("representations", `List []);
                            ];
                        bidirectional = false;
                      };
                    ];
                  referenced_by = [];
                  annotations = [];
                  further =
                    Some
                      [
                        ( "res-b",
                          {
                            connections = [];
                            referenced_by =
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-d-b");
                                    ("motivation", `String "linking");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-d") ] );
                                    ( "body",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-b");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "created",
                                      `String "2020-03-04T05:06:07.000Z" );
                                  ];
                              ];
                          } );
                        ( "res-d",
                          {
                            connections =
                              [
                                {
                                  resource =
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String "https://schema.org/" );
                                        ("@id", `String "res-b");
                                        ("name", `String "B");
                                        ("representations", `List []);
                                      ];
                                  bidirectional = false;
                                };
                              ];
                            referenced_by = [];
                          } );
                      ];
                };
              views = [];
              applied = false;
              waited = 0;
              knowledge_graph =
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
                              ("id", `String "res-b");
                              ("type", `String "resource");
                              ("label", `String "B");
                              ("entityTypes", `List []);
                            ];
                          `Assoc
                            [
                              ("id", `String "res-d");
                              ("type", `String "resource");
                              ("label", `String "res-d");
                              ("entityTypes", `List []);
                            ];
                        ] );
                    ( "edges",
                      `List
                        [
                          `Assoc
                            [
                              ("source", `String "res-main");
                              ("target", `String "res-b");
                              ("type", `String "link");
                              ("bidirectional", `Bool false);
                            ];
                          `Assoc
                            [
                              ("source", `String "res-d");
                              ("target", `String "res-b");
                              ("type", `String "link");
                            ];
                        ] );
                  ];
            };
        ]
        @ at_the_bounds;
    }
