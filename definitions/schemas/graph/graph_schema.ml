open Xynolog_protocol_schema

let v =
  Author.table_schema "graph" "schema"
    (Author.schema
       ~description:
         "definitions/tables/graph/schema.ml: the shape of the graph a store \
          keeps, as a reader of the store finds it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "nodes",
             Author.schema ~description:"Each kind of node the graph holds."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "resource",
                     Author.schema
                       ~description:
                         "A kind of node: its label, the codec row it holds, \
                          the property it is one of its kind by, and the \
                          properties a reader finds one by."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "label",
                             Author.schema ~description:"Its label."
                               ~type_:[ String ] ~pattern:"^[A-Z][A-Za-z]*$" ()
                           );
                           ( "row",
                             Author.schema
                               ~description:
                                 "The part of \
                                  definitions/tables/graph/codec_cases.ml \
                                  whose `properties` and `json` are the node's \
                                  properties. A node without one holds its key \
                                  alone."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "key",
                             Author.schema
                               ~description:
                                 "The property no two nodes of its kind share."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "lookups",
                             Author.schema
                               ~description:
                                 "The properties other than its key that a \
                                  reader finds a node of its kind by."
                               ~type_:[ Array ]
                               ~items:
                                 (Author.schema ~type_:[ String ] ~min_length:1
                                    ())
                               ~unique_items:true () );
                         ]
                       ~required:[ "label"; "key"; "lookups" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "annotation",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/nodes/properties/resource")
                       () );
                   ( "entityType",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/nodes/properties/resource")
                       () );
                   ( "conversation",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/nodes/properties/resource")
                       () );
                   ( "turn",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/nodes/properties/resource")
                       () );
                 ]
               ~required:
                 [
                   "resource";
                   "annotation";
                   "entityType";
                   "conversation";
                   "turn";
                 ]
               ~additional_properties:(Boolean_schema false) () );
           ( "relationships",
             Author.schema
               ~description:"Each kind of relationship the graph holds."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "belongsTo",
                     Author.schema
                       ~description:
                         "A kind of relationship: its type, the kind of node \
                          it goes from and the kind it goes to, and what it \
                          says."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "type",
                             Author.schema ~description:"Its type."
                               ~type_:[ String ] ~pattern:"^[A-Z][A-Z_]*$" () );
                           ( "from",
                             Author.schema
                               ~description:
                                 "The kind of node it goes from, by its name \
                                  under `nodes`."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "to",
                             Author.schema
                               ~description:
                                 "The kind of node it goes to, by its name \
                                  under `nodes`."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "says",
                             Author.schema ~description:"What one says."
                               ~type_:[ String ] ~min_length:1 () );
                         ]
                       ~required:[ "type"; "from"; "to"; "says" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "references",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/relationships/properties/belongsTo")
                       () );
                   ( "taggedAs",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/relationships/properties/belongsTo")
                       () );
                   ( "partOf",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/relationships/properties/belongsTo")
                       () );
                   ( "comesAfter",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/relationships/properties/belongsTo")
                       () );
                   ( "hasMessage",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/relationships/properties/belongsTo")
                       () );
                   ( "wasGiven",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/relationships/properties/belongsTo")
                       () );
                 ]
               ~required:
                 [
                   "belongsTo";
                   "references";
                   "taggedAs";
                   "partOf";
                   "comesAfter";
                   "hasMessage";
                   "wasGiven";
                 ]
               ~additional_properties:(Boolean_schema false) () );
           ( "stub",
             Author.schema
               ~description:
                 "What a relationship goes to and the graph has not been given \
                  yet: a node of its kind that holds its key and the marker, \
                  `true`, and nothing else. A node without the marker is no \
                  stub."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "node",
                     Author.schema
                       ~description:
                         "The kind of node a stub is, by its name under \
                          `nodes`."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "marker",
                     Author.schema
                       ~description:"The property that marks a stub."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "node"; "marker" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "$comment"; "nodes"; "relationships"; "stub" ]
       ~additional_properties:(Boolean_schema false) ())
