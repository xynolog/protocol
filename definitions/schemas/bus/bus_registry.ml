open Xynolog_protocol_schema

let v =
  Author.table_schema "bus" "registry"
    (Author.schema
       ~description:
         "definitions/tables/bus/registry.ml: the event bus's channels, their \
          payloads, and its request/reply operations."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "channelOrder",
             Author.schema
               ~description:"The two orders every SDK lists the channels in."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "eventMap",
                     Author.schema
                       ~description:
                         "Every channel, in the order the event map lists them."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "schemas",
                     Author.schema
                       ~description:
                         "Every channel, in the order the channel schemas list \
                          them."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                 ]
               ~required:[ "eventMap"; "schemas" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "channels",
             Author.schema ~description:"Every channel." ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema
                          ~description:
                            "A channel that carries a schema, and the one it \
                             is validated against on the wire, or none."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "channel",
                                Author.schema ~description:"The channel's name."
                                  ~type_:[ String ]
                                  ~pattern:"^[a-z]+:[a-z]+(-[a-z]+)*$" () );
                              ( "shape",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "schema" ]
                                  () );
                              ( "schema",
                                Author.schema
                                  ~description:
                                    "A component schema, by its name."
                                  ~type_:[ String ]
                                  ~pattern:"^[A-Z][A-Za-z0-9]*$" () );
                              ( "validate",
                                Author.schema
                                  ~any_of:
                                    [
                                      Author.schema
                                        ~ref_:
                                          (Author.local
                                             "/properties/channels/items/oneOf/0/properties/schema")
                                        ();
                                      Author.schema ~type_:[ Null ] ();
                                    ]
                                  () );
                              ( "docs",
                                Author.schema
                                  ~description:
                                    "Prose written about an entry: the blocks \
                                     before it, and a note after it."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "lead",
                                        Author.schema
                                          ~description:
                                            "The blocks written before the \
                                             entry."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~one_of:
                                                 [
                                                   Author.schema
                                                     ~description:
                                                       "A break in the listing."
                                                     ~type_:[ String ]
                                                     ~enum:[ String_literal "" ]
                                                     ();
                                                   Author.schema
                                                     ~title:"Section"
                                                     ~description:
                                                       "A heading of a part of \
                                                        the listing."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "section",
                                                           Author.schema
                                                             ~ref_:
                                                               (Author.local
                                                                  "/properties/docs/properties/eventName/items/oneOf/0")
                                                             () );
                                                       ]
                                                     ~required:[ "section" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                   Author.schema
                                                     ~title:"Comment"
                                                     ~description:
                                                       "A comment on what \
                                                        follows."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "comment",
                                                           Author.schema
                                                             ~ref_:
                                                               (Author.local
                                                                  "/properties/docs/properties/eventName")
                                                             () );
                                                       ]
                                                     ~required:[ "comment" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                   Author.schema ~title:"Doc"
                                                     ~description:
                                                       "A doc of the entry \
                                                        itself."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "doc",
                                                           Author.schema
                                                             ~ref_:
                                                               (Author.local
                                                                  "/properties/docs/properties/eventName")
                                                             () );
                                                       ]
                                                     ~required:[ "doc" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                 ]
                                               ())
                                          () );
                                      ( "trailing",
                                        Author.schema
                                          ~description:
                                            "A note after the entry on its \
                                             line, or \"\" for none."
                                          ~type_:[ String ] () );
                                    ]
                                  ~required:[ "lead"; "trailing" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "schemaDocs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                            ]
                          ~required:
                            [
                              "channel";
                              "shape";
                              "schema";
                              "validate";
                              "docs";
                              "schemaDocs";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:
                            "A channel that carries an envelope, which it is \
                             not validated against."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "channel",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/channel")
                                  () );
                              ( "shape",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "envelope" ]
                                  () );
                              ( "schema",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/schema")
                                  () );
                              ( "validate",
                                Author.schema
                                  ~description:
                                    "None: only a channel that carries a \
                                     schema is validated against one."
                                  ~type_:[ String; Null ] () );
                              ( "docs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                              ( "schemaDocs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                            ]
                          ~required:
                            [
                              "channel";
                              "shape";
                              "schema";
                              "validate";
                              "docs";
                              "schemaDocs";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:
                            "A channel that carries a stored event of the \
                             record, the event's payload, and the stream it is \
                             in; `enriched` is true or absent."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "channel",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/channel")
                                  () );
                              ( "shape",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "storedEvent" ]
                                  () );
                              ( "event",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/channel")
                                  () );
                              ( "payload",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/schema")
                                  () );
                              ( "enriched",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                              ( "stream",
                                Author.schema
                                  ~description:
                                    "The stream of the record the event is in."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "kind",
                                        Author.schema
                                          ~description:
                                            "What the stream is of. `streams` \
                                             in \
                                             definitions/tables/archivist/layout.ml \
                                             says what a stream of each kind \
                                             is called and where it is kept."
                                          ~type_:[ String ]
                                          ~enum:
                                            [
                                              String_literal "resource";
                                              String_literal "vocabulary";
                                              String_literal "principal";
                                              String_literal "conversation";
                                            ]
                                          () );
                                      ( "namedBy",
                                        Author.schema
                                          ~description:
                                            "The member of the stored event \
                                             that says which one, as a JSON \
                                             Pointer. Absent from a kind the \
                                             record has one stream of."
                                          ~type_:[ String ]
                                          ~pattern:"^(/[A-Za-z]+)+$" () );
                                    ]
                                  ~required:[ "kind" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "validate",
                                Author.schema
                                  ~description:
                                    "None: only a channel that carries a \
                                     schema is validated against one."
                                  ~type_:[ String; Null ] () );
                              ( "docs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                              ( "schemaDocs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                            ]
                          ~required:
                            [
                              "channel";
                              "shape";
                              "event";
                              "payload";
                              "stream";
                              "validate";
                              "docs";
                              "schemaDocs";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A channel that carries nothing."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "channel",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/channel")
                                  () );
                              ( "shape",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "void" ] () );
                              ( "validate",
                                Author.schema
                                  ~description:
                                    "None: only a channel that carries a \
                                     schema is validated against one."
                                  ~type_:[ String; Null ] () );
                              ( "docs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                              ( "schemaDocs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                            ]
                          ~required:
                            [
                              "channel";
                              "shape";
                              "validate";
                              "docs";
                              "schemaDocs";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A channel that carries an empty object."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "channel",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/channel")
                                  () );
                              ( "shape",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "empty" ] () );
                              ( "validate",
                                Author.schema
                                  ~description:
                                    "None: only a channel that carries a \
                                     schema is validated against one."
                                  ~type_:[ String; Null ] () );
                              ( "docs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                              ( "schemaDocs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/channels/items/oneOf/0/properties/docs")
                                  () );
                            ]
                          ~required:
                            [
                              "channel";
                              "shape";
                              "validate";
                              "docs";
                              "schemaDocs";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
           ( "operations",
             Author.schema ~description:"Every operation." ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "A request/reply operation: the request's channel, its \
                       result's and its failure's."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "request",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            () );
                        ( "result",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            () );
                        ( "failure",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            () );
                        ( "answeredBy",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/services/items")
                            ~description:
                              "The one service that answers the request \
                               (CHANNELS.md: an operation's request reaches \
                               the one service that answers it)."
                            () );
                        ( "docs",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/docs")
                            () );
                      ]
                    ~required:
                      [ "request"; "result"; "failure"; "answeredBy"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "docs",
             Author.schema
               ~description:
                 "The docs of the types every SDK derives from the registry."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "eventName",
                     Author.schema
                       ~description:
                         "Prose: a list of paragraphs, each a text or a list \
                          of items."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~one_of:
                              [
                                Author.schema ~description:"One line of words."
                                  ~type_:[ String ] ~min_length:1 ();
                                Author.schema ~description:"A list of items."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "items",
                                        Author.schema ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/docs/properties/eventName/items/oneOf/0")
                                               ())
                                          ~min_items:1 () );
                                    ]
                                  ~required:[ "items" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            ())
                       ~min_items:1 () );
                   ( "enrichedEvents",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "channelSchemas",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "emittableChannel",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                 ]
               ~required:
                 [
                   "eventName";
                   "enrichedEvents";
                   "channelSchemas";
                   "emittableChannel";
                 ]
               ~additional_properties:(Boolean_schema false) () );
           ( "inProcess",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "doc",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "channels",
                     Author.schema
                       ~description:"The channels that never leave a process."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                 ]
               ~required:[ "doc"; "channels" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "kind",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "doc",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "command",
                     Author.schema ~description:"The command channels."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "event",
                     Author.schema ~description:"The event channels."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                 ]
               ~required:[ "doc"; "command"; "event" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "audience",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "doc",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "everyone",
                     Author.schema
                       ~description:"The channels every subscriber hears."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "scoped",
                     Author.schema
                       ~description:
                         "The channels heard within a resource's scope."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "declared",
                     Author.schema
                       ~description:"The channels a subscriber declares."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                 ]
               ~required:[ "doc"; "everyone"; "scoped"; "declared" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "effect",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "doc",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "writes",
                     Author.schema ~description:"The channels that write."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "reads",
                     Author.schema ~description:"The channels that read."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                 ]
               ~required:[ "doc"; "writes"; "reads" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "mayEmit",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "doc",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "anyone",
                     Author.schema
                       ~description:"The channels any principal may emit."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "roles",
                     Author.schema
                       ~description:
                         "Each role, with the channels only a principal \
                          holding it may emit. Where a worker answers an \
                          operation, one role lists its result and its \
                          failure, since a worker does not hold the role \
                          `replies` names."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "role",
                                  Author.schema ~description:"The role."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "channels",
                                  Author.schema
                                    ~description:
                                      "The channels only its holders may emit."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/channels/items/oneOf/0/properties/channel")
                                         ())
                                    ~unique_items:true () );
                              ]
                            ~required:[ "role"; "channels" ]
                            ~additional_properties:(Boolean_schema false) ())
                       () );
                   ( "nobody",
                     Author.schema
                       ~description:
                         "The channels no principal may emit, which the \
                          gateway publishes itself."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "replies",
                     Author.schema
                       ~description:
                         "The role a principal must hold to emit an \
                          operation's result or failure, unless `roles` lists \
                          them under another."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "doc"; "anyone"; "roles"; "nobody"; "replies" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "instrument",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "doc",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/docs/properties/eventName")
                       () );
                   ( "field",
                     Author.schema
                       ~description:
                         "The payload's field that states an instrument."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "takes",
                     Author.schema
                       ~description:
                         "The channels whose emitter may state an instrument."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/channels/items/oneOf/0/properties/channel")
                            ())
                       ~unique_items:true () );
                   ( "takesNone",
                     Author.schema
                       ~description:
                         "The channels that take no instrument, by the reason \
                          they take none."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "why",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Case_table.v
                                         "/properties/cases/items/properties/why")
                                    () );
                                ( "channels",
                                  Author.schema
                                    ~description:"The channels it is true of."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/channels/items/oneOf/0/properties/channel")
                                         ())
                                    ~min_items:1 ~unique_items:true () );
                              ]
                            ~required:[ "why"; "channels" ]
                            ~additional_properties:(Boolean_schema false) ())
                       () );
                 ]
               ~required:[ "doc"; "field"; "takes"; "takesNone" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "trace",
             Author.schema
               ~description:
                 "The field of a relayed frame's payload that carries its \
                  trace."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "meaning",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/docs/properties/eventName/items/oneOf/0")
                       () );
                   ( "field",
                     Author.schema ~description:"The payload's field."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "meaning"; "field" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "stamps",
             Author.schema
               ~description:
                 "The members of an emitted payload the gateway writes."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "meaning",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/docs/properties/eventName/items/oneOf/0")
                       () );
                   ( "emitter",
                     Author.schema
                       ~description:"The member that names the emitter."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "roles",
                     Author.schema
                       ~description:"The member that holds its token's roles."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "meaning"; "emitter"; "roles" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:
         [
           "$comment";
           "channelOrder";
           "channels";
           "operations";
           "docs";
           "inProcess";
           "kind";
           "audience";
           "effect";
           "mayEmit";
           "instrument";
           "trace";
           "stamps";
         ]
       ~additional_properties:(Boolean_schema false) ())

(* What a stream of the record is of, as each table that names one refers to
   it. *)
let stream_kind =
  Author.ref_at v
    "/properties/channels/items/oneOf/2/properties/stream/properties/kind"
