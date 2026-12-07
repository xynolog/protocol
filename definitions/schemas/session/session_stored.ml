open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "stored"
    (Author.schema
       ~description:
         "definitions/tables/session/stored.ml: what a registry of knowledge \
          bases keeps in a SessionStorage, and what the sessions it makes keep \
          there."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "keys",
             Author.schema ~description:"The fixed keys." ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "member",
                          Author.schema
                            ~description:
                              "The constant's name, as \
                               definitions/tables/client/surface.ml names it."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "key",
                          Author.schema ~description:"The key."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "docs",
                          Author.schema
                            ~description:"Its documentation, in prose."
                            ~type_:[ String ] ~pattern:"\\S" () );
                      ]
                    ~required:[ "member"; "key"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "sessionKeyPrefix",
             Author.schema
               ~description:
                 "What begins the key a knowledge base's stored session is \
                  kept under."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "prefix",
                     Author.schema ~description:"The prefix." ~type_:[ String ]
                       ~min_length:1 () );
                   ( "docs",
                     Author.schema ~description:"Its documentation, in prose."
                       ~type_:[ String ] ~pattern:"\\S" () );
                 ]
               ~required:[ "prefix"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "lastEventIdKeyPrefix",
             Author.schema
               ~description:
                 "What begins the key of what a session keeps of its stream \
                  for one person."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "prefix",
                     Author.schema ~description:"The prefix." ~type_:[ String ]
                       ~min_length:1 () );
                   ( "docs",
                     Author.schema ~description:"Its documentation, in prose."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "example",
                     Author.schema ~description:"One key, worked out."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "kbId",
                             Author.schema ~description:"A knowledge base's id."
                               ~type_:[ String ] ~min_length:1 () );
                           ("did", Author.schema ~ref_:(Author.ref User_id.v) ());
                           ( "key",
                             Author.schema ~description:"The key they make."
                               ~type_:[ String ] ~min_length:1 () );
                         ]
                       ~required:[ "kbId"; "did"; "key" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:[ "prefix"; "docs"; "example" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "cacheKeyPrefix",
             Author.schema
               ~description:
                 "What begins the key of what a client keeps of a query for \
                  one person."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "prefix",
                     Author.schema ~description:"The prefix." ~type_:[ String ]
                       ~min_length:1 () );
                   ( "docs",
                     Author.schema ~description:"Its documentation, in prose."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "example",
                     Author.schema ~description:"One key, worked out."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "kbId",
                             Author.schema ~description:"A knowledge base's id."
                               ~type_:[ String ] ~min_length:1 () );
                           ("did", Author.schema ~ref_:(Author.ref User_id.v) ());
                           ( "query",
                             Author.schema ~description:"A query's name."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "key",
                             Author.schema ~description:"The key they make."
                               ~type_:[ String ] ~min_length:1 () );
                         ]
                       ~required:[ "kbId"; "did"; "query"; "key" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:[ "prefix"; "docs"; "example" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "wholeKey",
             Author.schema
               ~description:
                 "The key a kept query that is per nothing keeps its one entry \
                  under."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "key",
                     Author.schema ~description:"The key." ~type_:[ String ]
                       ~min_length:1 () );
                   ( "docs",
                     Author.schema ~description:"Its documentation, in prose."
                       ~type_:[ String ] ~pattern:"\\S" () );
                 ]
               ~required:[ "key"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "storedSession",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~comment:
                 "A JSON Schema of what is kept of a sign-in, under \
                  `sessionKeyPrefix`: JSON, as it is given."
               () );
           ( "pendingAuthorization",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~comment:
                 "A JSON Schema of what a sign-in by a page redirect \
                  remembers, under `pendingAuthorizationKey`: JSON, as it is \
                  given."
               () );
           ( "openResource",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~comment:
                 "A JSON Schema of a resource open in a knowledge base, each \
                  entry of a list under `openResourcesByKbKey`: JSON, as it is \
                  given."
               () );
           ( "cacheDocument",
             Author.schema
               ~comment:
                 "A JSON Schema of what a client keeps of one query, under \
                  `cacheKeyPrefix`: JSON, as it is given."
               () );
           ( "lastEventIds",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~comment:
                 "A JSON Schema of where a knowledge base's stream was, under \
                  `lastEventIdKeyPrefix`: JSON, as it is given."
               () );
         ]
       ~required:
         [
           "$comment";
           "keys";
           "sessionKeyPrefix";
           "lastEventIdKeyPrefix";
           "cacheKeyPrefix";
           "wholeKey";
           "storedSession";
           "pendingAuthorization";
           "openResource";
           "cacheDocument";
           "lastEventIds";
         ]
       ~additional_properties:(Boolean_schema false) ())
