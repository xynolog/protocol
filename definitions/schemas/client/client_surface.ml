open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "surface"
    (Author.schema
       ~description:
         "definitions/tables/client/surface.ml: the surface of a Xynolog \
          client: its namespaces and methods, what a worker is handed, its \
          state units, its bus, its storage, its modules and its clock."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "shapes",
             Author.schema
               ~description:"Each shape a method returns, with what it is."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "promise",
                     Author.schema
                       ~description:"What a `promise` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "stream",
                     Author.schema
                       ~description:"What a `stream` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "delegation",
                     Author.schema
                       ~description:"What a `delegation` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "upload",
                     Author.schema
                       ~description:"What a `upload` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "cache",
                     Author.schema ~description:"What a `cache` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "signal",
                     Author.schema
                       ~description:"What a `signal` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "count",
                     Author.schema ~description:"What a `count` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "events",
                     Author.schema
                       ~description:"What a `events` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "claims",
                     Author.schema
                       ~description:"What a `claims` method returns."
                       ~type_:[ String ] ~pattern:"\\S" () );
                 ]
               ~required:
                 [
                   "promise";
                   "stream";
                   "delegation";
                   "upload";
                   "cache";
                   "signal";
                   "count";
                   "events";
                   "claims";
                 ]
               ~additional_properties:(Boolean_schema false) () );
           ( "via",
             Author.schema
               ~description:
                 "Each way a method reaches what it does, with what it is."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "request",
                     Author.schema
                       ~description:"What a `request` method does first."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "emit",
                     Author.schema
                       ~description:"What a `emit` method does first."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "local",
                     Author.schema
                       ~description:"What a `local` method does first."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "content",
                     Author.schema
                       ~description:"What a `content` method does first."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "gateway",
                     Author.schema
                       ~description:"What a `gateway` method does first."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "observes",
                     Author.schema
                       ~description:"What a `observes` method does first."
                       ~type_:[ String ] ~pattern:"\\S" () );
                 ]
               ~required:
                 [
                   "request"; "emit"; "local"; "content"; "gateway"; "observes";
                 ]
               ~additional_properties:(Boolean_schema false) () );
           ( "fixtures",
             Author.schema
               ~description:"The values a case names by `{\"$fixture\": name}`."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "context",
                     Author.schema ~ref_:(Author.ref Gathered_context.v) () );
                   ( "selector",
                     Author.schema ~ref_:(Author.ref Text_quote_selector.v) ()
                   );
                 ]
               ~required:[ "context"; "selector" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "namespaces",
             Author.schema ~description:"Every namespace of a client."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "namespace",
                          Author.schema
                            ~description:"The namespace, in camelCase."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "docs",
                          Author.schema ~description:"What the namespace is."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "methods",
                          Author.schema ~description:"The namespace's methods."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "method",
                                       Author.schema
                                         ~description:
                                           "The method, in camelCase."
                                         ~type_:[ String ] ~min_length:1 () );
                                     ( "shape",
                                       Author.schema
                                         ~description:
                                           "What the method returns: a key of \
                                            `shapes`."
                                         ~type_:[ String ]
                                         ~enum:
                                           [
                                             String_literal "promise";
                                             String_literal "stream";
                                             String_literal "delegation";
                                             String_literal "upload";
                                             String_literal "cache";
                                             String_literal "signal";
                                             String_literal "count";
                                             String_literal "events";
                                             String_literal "claims";
                                           ]
                                         () );
                                     ( "via",
                                       Author.schema
                                         ~description:
                                           "What the method does first: one \
                                            key of `via`."
                                         ~one_of:
                                           [
                                             Author.schema ~title:"Request"
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "request",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Bus_frame.v
                                                            "/properties/channel")
                                                       () );
                                                 ]
                                               ~required:[ "request" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~title:"Emit"
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "emit",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Bus_frame.v
                                                            "/properties/channel")
                                                       () );
                                                 ]
                                               ~required:[ "emit" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~title:"Local"
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "local",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Bus_frame.v
                                                            "/properties/channel")
                                                       () );
                                                 ]
                                               ~required:[ "local" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~title:"Content"
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "content",
                                                     Author.schema
                                                       ~description:
                                                         "An operation of the \
                                                          content transport."
                                                       ~type_:[ String ]
                                                       ~min_length:1 () );
                                                 ]
                                               ~required:[ "content" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~title:"Gateway"
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "gateway",
                                                     Author.schema
                                                       ~description:
                                                         "One of the gateway's \
                                                          own operations."
                                                       ~type_:[ String ]
                                                       ~min_length:1 () );
                                                 ]
                                               ~required:[ "gateway" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~title:"Observes"
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "observes",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Bus_frame.v
                                                            "/properties/channel")
                                                       () );
                                                 ]
                                               ~required:[ "observes" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                           ]
                                         () );
                                     ( "parameters",
                                       Author.schema
                                         ~description:
                                           "What the method takes, in order: \
                                            each parameter by its name, the \
                                            name a case's `args` give it, with \
                                            what it is, and whether a caller \
                                            must give it. Empty when the \
                                            method takes nothing."
                                         ~type_:[ Array ]
                                         ~items:
                                           (Author.schema
                                              ~one_of:
                                                [
                                                  Author.schema ~title:"Value"
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "parameter",
                                                          Author.schema
                                                            ~description:
                                                              "The parameter, \
                                                               in camelCase."
                                                            ~type_:[ String ]
                                                            ~pattern:
                                                              "^[a-z][A-Za-z]*$"
                                                            () );
                                                        ( "schema",
                                                          Author.schema
                                                            ~description:
                                                              "What the \
                                                               parameter is. \
                                                               Left out where \
                                                               it is the SDK's \
                                                               own: its error, \
                                                               which no schema \
                                                               states."
                                                            ~one_of:
                                                              [
                                                                Author.schema
                                                                  ~title:
                                                                    "Reference"
                                                                  ~type_:
                                                                    [ Object ]
                                                                  ~properties:
                                                                    [
                                                                      ( "$ref",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "The \
                                                                             $id \
                                                                             of \
                                                                             a \
                                                                             component, \
                                                                             a \
                                                                             member \
                                                                             within \
                                                                             one, \
                                                                             or \
                                                                             a \
                                                                             client \
                                                                             type \
                                                                             of \
                                                                             definitions/schemas/client/types: \
                                                                             an \
                                                                             object \
                                                                             is \
                                                                             always \
                                                                             one \
                                                                             of \
                                                                             these, \
                                                                             so \
                                                                             that \
                                                                             it \
                                                                             is \
                                                                             named."
                                                                          ~type_:
                                                                            [
                                                                              String;
                                                                            ]
                                                                          ~pattern:
                                                                            "^https://xynolog\\.org/protocol/[A-Z][A-Za-z]*\\.json(#(/properties/[a-z][A-Za-z]*)+)?$"
                                                                          () );
                                                                      ( "typeArguments",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "What \
                                                                             each \
                                                                             of \
                                                                             the \
                                                                             client \
                                                                             type's \
                                                                             type \
                                                                             parameters \
                                                                             is \
                                                                             here, \
                                                                             by \
                                                                             its \
                                                                             name: \
                                                                             a \
                                                                             type \
                                                                             parameter \
                                                                             of \
                                                                             the \
                                                                             unit \
                                                                             it \
                                                                             is \
                                                                             given \
                                                                             in, \
                                                                             or \
                                                                             a \
                                                                             schema \
                                                                             a \
                                                                             value \
                                                                             decides; \
                                                                             one \
                                                                             for \
                                                                             each \
                                                                             the \
                                                                             client \
                                                                             type's \
                                                                             x-xynolog-typeParameters \
                                                                             states, \
                                                                             and \
                                                                             only \
                                                                             where \
                                                                             it \
                                                                             states \
                                                                             any."
                                                                          ~type_:
                                                                            [
                                                                              Object;
                                                                            ]
                                                                          ~additional_properties:
                                                                            (Author
                                                                             .schema
                                                                               ~one_of:
                                                                                [
                                                                                Author
                                                                                .schema
                                                                                ~ref_:
                                                                                (
                                                                                Author
                                                                                .local
                                                                                "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/2")
                                                                                ();
                                                                                Author
                                                                                .schema
                                                                                ~ref_:
                                                                                (
                                                                                Author
                                                                                .local
                                                                                "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/3")
                                                                                ();
                                                                                ]
                                                                               ())
                                                                          ~min_properties:
                                                                            1
                                                                          () );
                                                                    ]
                                                                  ~required:
                                                                    [ "$ref" ]
                                                                  ~additional_properties:
                                                                    (Boolean_schema
                                                                       false) ();
                                                                Author.schema
                                                                  ~title:
                                                                    "Scalar"
                                                                  ~type_:
                                                                    [ Object ]
                                                                  ~properties:
                                                                    [
                                                                      ( "type",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "The \
                                                                             value's \
                                                                             type, \
                                                                             where \
                                                                             no \
                                                                             component \
                                                                             states \
                                                                             one."
                                                                          ~type_:
                                                                            [
                                                                              String;
                                                                            ]
                                                                          ~enum:
                                                                            [
                                                                              String_literal
                                                                                "integer";
                                                                              String_literal
                                                                                "string";
                                                                              String_literal
                                                                                "boolean";
                                                                            ]
                                                                          () );
                                                                      ( "minimum",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "The \
                                                                             least \
                                                                             an \
                                                                             integer \
                                                                             may \
                                                                             be."
                                                                          ~type_:
                                                                            [
                                                                              Integer;
                                                                            ]
                                                                          ~minimum:
                                                                            (-9007199254740991.)
                                                                          ~maximum:
                                                                            9007199254740991.
                                                                          () );
                                                                      ( "maximum",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "The \
                                                                             most \
                                                                             an \
                                                                             integer \
                                                                             may \
                                                                             be."
                                                                          ~type_:
                                                                            [
                                                                              Integer;
                                                                            ]
                                                                          ~minimum:
                                                                            (-9007199254740991.)
                                                                          ~maximum:
                                                                            9007199254740991.
                                                                          () );
                                                                      ( "format",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "The \
                                                                             string's \
                                                                             format, \
                                                                             where \
                                                                             it \
                                                                             has \
                                                                             one: \
                                                                             `date-time` \
                                                                             is \
                                                                             an \
                                                                             RFC \
                                                                             3339 \
                                                                             time."
                                                                          ~type_:
                                                                            [
                                                                              String;
                                                                            ]
                                                                          ~enum:
                                                                            [
                                                                              String_literal
                                                                                "date-time";
                                                                            ]
                                                                          () );
                                                                      ( "description",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "What \
                                                                             the \
                                                                             value \
                                                                             is."
                                                                          ~type_:
                                                                            [
                                                                              String;
                                                                            ]
                                                                          ~pattern:
                                                                            "\\S"
                                                                          () );
                                                                    ]
                                                                  ~required:
                                                                    [
                                                                      "type";
                                                                      "description";
                                                                    ]
                                                                  ~additional_properties:
                                                                    (Boolean_schema
                                                                       false) ();
                                                                Author.schema
                                                                  ~title:
                                                                    "TypeParameter"
                                                                  ~type_:
                                                                    [ Object ]
                                                                  ~properties:
                                                                    [
                                                                      ( "typeParameter",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "A \
                                                                             type \
                                                                             parameter \
                                                                             of \
                                                                             the \
                                                                             state \
                                                                             unit \
                                                                             the \
                                                                             member \
                                                                             is \
                                                                             of, \
                                                                             by \
                                                                             its \
                                                                             name: \
                                                                             what \
                                                                             it \
                                                                             is, \
                                                                             the \
                                                                             unit's \
                                                                             maker \
                                                                             says."
                                                                          ~type_:
                                                                            [
                                                                              String;
                                                                            ]
                                                                          ~pattern:
                                                                            "^[A-Z][A-Za-z]*$"
                                                                          () );
                                                                    ]
                                                                  ~required:
                                                                    [
                                                                      "typeParameter";
                                                                    ]
                                                                  ~additional_properties:
                                                                    (Boolean_schema
                                                                       false) ();
                                                                Author.schema
                                                                  ~title:
                                                                    "Decided"
                                                                  ~type_:
                                                                    [ Object ]
                                                                  ~properties:
                                                                    [
                                                                      ( "decided",
                                                                        Author
                                                                        .schema
                                                                          ~description:
                                                                            "What \
                                                                             a \
                                                                             value \
                                                                             decides: \
                                                                             the \
                                                                             schema \
                                                                             a \
                                                                             table \
                                                                             names \
                                                                             for \
                                                                             it."
                                                                          ~type_:
                                                                            [
                                                                              Object;
                                                                            ]
                                                                          ~properties:
                                                                            [
                                                                              ( "by",
                                                                                Author
                                                                                .schema
                                                                                ~description:
                                                                                "What \
                                                                                decides \
                                                                                it."
                                                                                ~one_of:
                                                                                [
                                                                                Author
                                                                                .schema
                                                                                ~title:
                                                                                "ByMember"
                                                                                ~type_:
                                                                                [
                                                                                Object;
                                                                                ]
                                                                                ~properties:
                                                                                [
                                                                                ( 
                                                                                "member",
                                                                                Author
                                                                                .schema
                                                                                ~description:
                                                                                "A \
                                                                                member \
                                                                                beside \
                                                                                the \
                                                                                function, \
                                                                                whose \
                                                                                value \
                                                                                is \
                                                                                of \
                                                                                an \
                                                                                enum: \
                                                                                the \
                                                                                schema \
                                                                                is \
                                                                                what \
                                                                                the \
                                                                                function's \
                                                                                `takes` \
                                                                                names \
                                                                                for \
                                                                                it."
                                                                                ~type_:
                                                                                [
                                                                                String;
                                                                                ]
                                                                                ~min_length:
                                                                                1
                                                                                ()
                                                                                );
                                                                                ]
                                                                                ~required:
                                                                                [
                                                                                "member";
                                                                                ]
                                                                                ~additional_properties:
                                                                                (
                                                                                Boolean_schema
                                                                                false)
                                                                                ();
                                                                                Author
                                                                                .schema
                                                                                ~title:
                                                                                "ByParameter"
                                                                                ~type_:
                                                                                [
                                                                                Object;
                                                                                ]
                                                                                ~properties:
                                                                                [
                                                                                ( 
                                                                                "parameter",
                                                                                Author
                                                                                .schema
                                                                                ~description:
                                                                                "Another \
                                                                                parameter \
                                                                                of \
                                                                                the \
                                                                                function, \
                                                                                whose \
                                                                                value \
                                                                                names \
                                                                                a \
                                                                                channel \
                                                                                or \
                                                                                an \
                                                                                operation \
                                                                                of \
                                                                                definitions/tables/bus/registry.ml: \
                                                                                the \
                                                                                schema \
                                                                                is \
                                                                                what \
                                                                                the \
                                                                                registry \
                                                                                states \
                                                                                the \
                                                                                channel, \
                                                                                or \
                                                                                the \
                                                                                operation's \
                                                                                request \
                                                                                or \
                                                                                result, \
                                                                                carries."
                                                                                ~type_:
                                                                                [
                                                                                String;
                                                                                ]
                                                                                ~pattern:
                                                                                "^[a-z][A-Za-z]*$"
                                                                                ()
                                                                                );
                                                                                ]
                                                                                ~required:
                                                                                [
                                                                                "parameter";
                                                                                ]
                                                                                ~additional_properties:
                                                                                (
                                                                                Boolean_schema
                                                                                false)
                                                                                ();
                                                                                ]
                                                                                ()
                                                                              );
                                                                              ( "in",
                                                                                Author
                                                                                .schema
                                                                                ~description:
                                                                                "The \
                                                                                table \
                                                                                that \
                                                                                names \
                                                                                the \
                                                                                schema: \
                                                                                `takes`, \
                                                                                the \
                                                                                member's \
                                                                                own, \
                                                                                by \
                                                                                each \
                                                                                of \
                                                                                the \
                                                                                enum's \
                                                                                values \
                                                                                in \
                                                                                its \
                                                                                order; \
                                                                                `channels`, \
                                                                                what \
                                                                                definitions/tables/bus/registry.ml \
                                                                                states \
                                                                                a \
                                                                                channel \
                                                                                carries; \
                                                                                `request` \
                                                                                and \
                                                                                `result`, \
                                                                                what \
                                                                                it \
                                                                                states \
                                                                                an \
                                                                                operation's \
                                                                                request \
                                                                                or \
                                                                                its \
                                                                                result \
                                                                                carries."
                                                                                ~type_:
                                                                                [
                                                                                String;
                                                                                ]
                                                                                ~enum:
                                                                                [
                                                                                String_literal
                                                                                "takes";
                                                                                String_literal
                                                                                "channels";
                                                                                String_literal
                                                                                "request";
                                                                                String_literal
                                                                                "result";
                                                                                ]
                                                                                ()
                                                                              );
                                                                            ]
                                                                          ~required:
                                                                            [
                                                                              "by";
                                                                              "in";
                                                                            ]
                                                                          ~additional_properties:
                                                                            (Boolean_schema
                                                                               false)
                                                                          () );
                                                                    ]
                                                                  ~required:
                                                                    [
                                                                      "decided";
                                                                    ]
                                                                  ~additional_properties:
                                                                    (Boolean_schema
                                                                       false) ();
                                                              ]
                                                            () );
                                                        ( "required",
                                                          Author.schema
                                                            ~description:
                                                              "Whether a \
                                                               caller must \
                                                               give it. A \
                                                               parameter a \
                                                               caller need not \
                                                               give is left \
                                                               out; null is a \
                                                               value, which a \
                                                               caller gives \
                                                               only where the \
                                                               parameter is \
                                                               absent."
                                                            ~type_:[ Boolean ]
                                                            () );
                                                        ( "absent",
                                                          Author.schema
                                                            ~description:
                                                              "Whether a \
                                                               caller may give \
                                                               null, for \
                                                               nothing: apart \
                                                               from \
                                                               `required`, \
                                                               which says \
                                                               whether it may \
                                                               be left out. \
                                                               Left out, it is \
                                                               false."
                                                            ~type_:[ Boolean ]
                                                            () );
                                                        ( "refused",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/0")
                                                            ~comment:
                                                              "What a caller \
                                                               may give in its \
                                                               place: the \
                                                               refusal a \
                                                               stream gives in \
                                                               place of a \
                                                               frame, as a \
                                                               stream's \
                                                               `refused` \
                                                               states it. Left \
                                                               out, it takes \
                                                               nothing else."
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "parameter"; "required";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ();
                                                  Author.schema ~title:"Handed"
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "parameter",
                                                          Author.schema
                                                            ~description:
                                                              "The parameter, \
                                                               in camelCase."
                                                            ~type_:[ String ]
                                                            ~pattern:
                                                              "^[a-z][A-Za-z]*$"
                                                            () );
                                                        ( "handed",
                                                          Author.schema
                                                            ~description:
                                                              "The handed of \
                                                               `worker` that \
                                                               it is: a thing \
                                                               of the caller's \
                                                               own, which they \
                                                               made before the \
                                                               call and keep \
                                                               after it."
                                                            ~type_:[ String ]
                                                            ~pattern:
                                                              "^[a-z][A-Za-z]*$"
                                                            () );
                                                        ( "schema",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                            ~comment:
                                                              "The component \
                                                               it is made of, \
                                                               which is what a \
                                                               case's `args` \
                                                               give for it."
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "parameter";
                                                        "handed";
                                                        "schema";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ();
                                                  Author.schema
                                                    ~title:"Callback"
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "parameter",
                                                          Author.schema
                                                            ~description:
                                                              "The parameter, \
                                                               in camelCase."
                                                            ~type_:[ String ]
                                                            ~pattern:
                                                              "^[a-z][A-Za-z]*$"
                                                            () );
                                                        ( "calls",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                            ~comment:
                                                              "What the \
                                                               callback is \
                                                               handed, each \
                                                               time it is \
                                                               called."
                                                            () );
                                                        ( "required",
                                                          Author.schema
                                                            ~description:
                                                              "Whether a \
                                                               caller must \
                                                               give it."
                                                            ~type_:[ Boolean ]
                                                            () );
                                                        ( "returns",
                                                          Author.schema
                                                            ~comment:
                                                              "What the \
                                                               callback gives \
                                                               back each time \
                                                               it is called: \
                                                               null when it \
                                                               gives nothing."
                                                            ~any_of:
                                                              [
                                                                Author.schema
                                                                  ~ref_:
                                                                    (Author
                                                                     .local
                                                                       "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                                  ();
                                                                Author.schema
                                                                  ~type_:
                                                                    [ Null ] ();
                                                              ]
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "parameter";
                                                        "calls";
                                                        "returns";
                                                        "required";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ();
                                                ]
                                              ())
                                         () );
                                     ( "returns",
                                       Author.schema
                                         ~description:
                                           "What the call gives its caller \
                                            once the SDK has unwrapped the \
                                            reply: the value a promise \
                                            resolves with, a stream's or a \
                                            delegation's final value, an \
                                            upload's created resource, a \
                                            cache's value, each event of an \
                                            `events` row (its channel's \
                                            schema, as \
                                            definitions/tables/bus/registry.ml \
                                            states it) and each job a `claims` \
                                            row holds. null when the call \
                                            gives nothing beyond its shape: a \
                                            promise that resolves with \
                                            nothing, and every `signal` and \
                                            `count` row, whose shape says all \
                                            it gives."
                                         ~any_of:
                                           [
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                               ();
                                             Author.schema ~type_:[ Null ] ();
                                           ]
                                         () );
                                     ( "cases",
                                       Author.schema
                                         ~description:
                                           "What calling the method does."
                                         ~type_:[ Array ]
                                         ~items:
                                           (Author.schema ~type_:[ Object ]
                                              ~properties:
                                                [
                                                  ( "why",
                                                    Author.schema
                                                      ~ref_:
                                                        (Author.ref_at
                                                           Case_table.v
                                                           "/properties/cases/items/properties/why")
                                                      () );
                                                  ( "args",
                                                    Author.schema
                                                      ~comment:
                                                        "The method's \
                                                         arguments, by its \
                                                         parameters' names, as \
                                                         the wire writes them, \
                                                         with `{\"$fixture\": \
                                                         name}`: JSON, as it \
                                                         is given."
                                                      () );
                                                  ( "sends",
                                                    Author.schema
                                                      ~comment:
                                                        "What the call sends \
                                                         first, with \
                                                         `{\"$fresh\": name}` \
                                                         for a value that the \
                                                         SDK makes anew for \
                                                         the call, the same \
                                                         wherever the case has \
                                                         that name: JSON, as \
                                                         it is given."
                                                      () );
                                                  ( "answers",
                                                    Author.schema
                                                      ~comment:
                                                        "What what it sent is \
                                                         answered with, or \
                                                         null: JSON, as it is \
                                                         given."
                                                      () );
                                                  ( "then",
                                                    Author.schema
                                                      ~description:
                                                        "What the call sends \
                                                         next, in order."
                                                      ~type_:[ Array ]
                                                      ~items:
                                                        (Author.schema
                                                           ~one_of:
                                                             [
                                                               Author.schema
                                                                 ~title:
                                                                   "Request"
                                                                 ~type_:
                                                                   [ Object ]
                                                                 ~properties:
                                                                   [
                                                                     ( "request",
                                                                       Author
                                                                       .schema
                                                                         ~ref_:
                                                                           (Author
                                                                            .ref_at
                                                                              Bus_frame
                                                                              .v
                                                                              "/properties/channel")
                                                                         () );
                                                                     ( "sends",
                                                                       Author
                                                                       .schema
                                                                         ~comment:
                                                                           "What \
                                                                            it \
                                                                            sends: \
                                                                            JSON, \
                                                                            as \
                                                                            it \
                                                                            is \
                                                                            given."
                                                                         () );
                                                                   ]
                                                                 ~required:
                                                                   [
                                                                     "request";
                                                                     "sends";
                                                                   ]
                                                                 ~additional_properties:
                                                                   (Boolean_schema
                                                                      false) ();
                                                               Author.schema
                                                                 ~title:
                                                                   "Content"
                                                                 ~type_:
                                                                   [ Object ]
                                                                 ~properties:
                                                                   [
                                                                     ( "content",
                                                                       Author
                                                                       .schema
                                                                         ~description:
                                                                           "An \
                                                                            operation \
                                                                            of \
                                                                            the \
                                                                            content \
                                                                            transport."
                                                                         ~type_:
                                                                           [
                                                                             String;
                                                                           ]
                                                                         ~min_length:
                                                                           1
                                                                         () );
                                                                     ( "sends",
                                                                       Author
                                                                       .schema
                                                                         ~comment:
                                                                           "What \
                                                                            it \
                                                                            sends: \
                                                                            JSON, \
                                                                            as \
                                                                            it \
                                                                            is \
                                                                            given."
                                                                         () );
                                                                   ]
                                                                 ~required:
                                                                   [
                                                                     "content";
                                                                     "sends";
                                                                   ]
                                                                 ~additional_properties:
                                                                   (Boolean_schema
                                                                      false) ();
                                                             ]
                                                           ())
                                                      ~min_items:1 () );
                                                  ( "correlationId",
                                                    Author.schema
                                                      ~description:
                                                        "The correlation id \
                                                         the call carries."
                                                      ~type_:[ String ]
                                                      ~min_length:1 () );
                                                ]
                                              ~required:[ "args"; "sends" ]
                                              ~additional_properties:
                                                (Boolean_schema false) ())
                                         ~min_items:1 () );
                                   ]
                                 ~required:
                                   [
                                     "method";
                                     "shape";
                                     "via";
                                     "parameters";
                                     "returns";
                                     "cases";
                                   ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            ~min_items:1 () );
                      ]
                    ~required:[ "namespace"; "docs"; "methods" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "worker",
             Author.schema
               ~description:"What a worker is, and what it is handed."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "handed",
                          Author.schema ~description:"What a worker is handed."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "docs",
                          Author.schema ~description:"What it is."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "record",
                          Author.schema
                            ~description:
                              "The client type, of client/types and by its \
                               name, whose properties are what it holds as \
                               data: each is one of its members, which are \
                               first, in its order, and take nothing. An SDK's \
                               handed has the record whole beside them, a \
                               value of that type."
                            ~type_:[ String ] ~pattern:"^[A-Z][A-Za-z0-9]*$" ()
                        );
                        ( "members",
                          Author.schema ~description:"Its members."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "member",
                                       Author.schema
                                         ~description:"The member, by its name."
                                         ~type_:[ String ] ~min_length:1 () );
                                     ( "named",
                                       Author.schema
                                         ~description:
                                           "Each SDK whose ecosystem names the \
                                            member, with its name and why."
                                         ~type_:[ Object ]
                                         ~additional_properties:
                                           (Author.schema ~type_:[ Object ]
                                              ~properties:
                                                [
                                                  ( "name",
                                                    Author.schema
                                                      ~description:
                                                        "The SDK's name for \
                                                         the member."
                                                      ~type_:[ String ]
                                                      ~min_length:1 () );
                                                  ( "why",
                                                    Author.schema
                                                      ~ref_:
                                                        (Author.ref_at
                                                           Case_table.v
                                                           "/properties/cases/items/properties/why")
                                                      () );
                                                ]
                                              ~required:[ "name"; "why" ]
                                              ~additional_properties:
                                                (Boolean_schema false) ())
                                         ~min_properties:1 () );
                                     ( "takes",
                                       Author.schema
                                         ~description:
                                           "Each verb whose job the member is \
                                            of, with the schema of what it \
                                            takes or gives."
                                         ~type_:[ Object ]
                                         ~additional_properties:
                                           (Author.schema
                                              ~ref_:
                                                (Author.ref_at Bus_registry.v
                                                   "/properties/channels/items/oneOf/0/properties/schema")
                                              ())
                                         ~min_properties:1 () );
                                     ( "gives",
                                       Author.schema
                                         ~description:
                                           "What the member gives its reader, \
                                            whatever the SDK spells it as: a \
                                            property or a call, a promise or a \
                                            callback, a watched value or an \
                                            observable. The schema it names is \
                                            Protocol's; the form, the type \
                                            each SDK holds it in."
                                         ~one_of:
                                           [
                                             Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "form",
                                                     Author.schema
                                                       ~description:
                                                         "Read when asked."
                                                       ~type_:[ String ]
                                                       ~enum:
                                                         [
                                                           String_literal
                                                             "value";
                                                         ] () );
                                                   ( "schema",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                       ~comment:
                                                         "What it holds. \
                                                          Absent when it is \
                                                          the SDK's own: its \
                                                          client, its error."
                                                       () );
                                                   ( "absent",
                                                     Author.schema
                                                       ~description:
                                                         "Whether it may hold \
                                                          nothing yet: the \
                                                          SDK's null, or its \
                                                          absent value. Left \
                                                          out when it always \
                                                          holds one."
                                                       ~type_:[ Boolean ] () );
                                                 ]
                                               ~required:[ "form" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "form",
                                                     Author.schema
                                                       ~description:
                                                         "A current value, and \
                                                          each change told to \
                                                          its readers."
                                                       ~type_:[ String ]
                                                       ~enum:
                                                         [
                                                           String_literal
                                                             "watched";
                                                         ]
                                                       () );
                                                   ( "schema",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                       ~comment:
                                                         "What it holds. \
                                                          Absent when it is \
                                                          the SDK's own: its \
                                                          client, its error."
                                                       () );
                                                   ( "absent",
                                                     Author.schema
                                                       ~description:
                                                         "Whether it may hold \
                                                          nothing yet: the \
                                                          SDK's null, or its \
                                                          absent value. Left \
                                                          out when it always \
                                                          holds one."
                                                       ~type_:[ Boolean ] () );
                                                 ]
                                               ~required:[ "form" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "form",
                                                     Author.schema
                                                       ~description:
                                                         "Each of what it \
                                                          tells, as it tells \
                                                          it, with no current \
                                                          value."
                                                       ~type_:[ String ]
                                                       ~enum:
                                                         [
                                                           String_literal
                                                             "stream";
                                                         ]
                                                       () );
                                                   ( "schema",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                       ~comment:
                                                         "Each of what it \
                                                          tells. Absent when \
                                                          it is the SDK's own: \
                                                          its error."
                                                       () );
                                                 ]
                                               ~required:[ "form" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "form",
                                                     Author.schema
                                                       ~description:
                                                         "Settles once, giving \
                                                          nothing."
                                                       ~type_:[ String ]
                                                       ~enum:
                                                         [
                                                           String_literal
                                                             "settles";
                                                         ]
                                                       () );
                                                 ]
                                               ~required:[ "form" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "form",
                                                     Author.schema
                                                       ~description:
                                                         "Tells its reader a \
                                                          cancellation, in the \
                                                          SDK's own type of \
                                                          one."
                                                       ~type_:[ String ]
                                                       ~enum:
                                                         [
                                                           String_literal
                                                             "cancels";
                                                         ]
                                                       () );
                                                 ]
                                               ~required:[ "form" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                             Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "form",
                                                     Author.schema
                                                       ~description:
                                                         "A call that takes \
                                                          what it is given."
                                                       ~type_:[ String ]
                                                       ~enum:
                                                         [
                                                           String_literal
                                                             "function";
                                                         ]
                                                       () );
                                                   ( "signature",
                                                     Author.schema
                                                       ~description:
                                                         "What it takes and \
                                                          what it gives back. \
                                                          Left out, both are \
                                                          the SDK's to type (a \
                                                          cache's persister \
                                                          and its queries), \
                                                          and stated nowhere."
                                                       ~type_:[ Object ]
                                                       ~properties:
                                                         [
                                                           ( "parameters",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/namespaces/items/properties/methods/items/properties/parameters")
                                                               ~comment:
                                                                 "What it \
                                                                  takes, as a \
                                                                  method's \
                                                                  parameters \
                                                                  are stated."
                                                               () );
                                                           ( "returns",
                                                             Author.schema
                                                               ~comment:
                                                                 "What it \
                                                                  gives back: \
                                                                  as a \
                                                                  method's \
                                                                  returns are \
                                                                  stated, null \
                                                                  when it \
                                                                  gives \
                                                                  nothing; or, \
                                                                  where what \
                                                                  it gives is \
                                                                  no schema \
                                                                  but a thing \
                                                                  of the \
                                                                  surface's \
                                                                  own, a \
                                                                  handed of \
                                                                  `worker` or \
                                                                  a function \
                                                                  as a member \
                                                                  beside it \
                                                                  gives."
                                                               ~one_of:
                                                                 [
                                                                   Author.schema
                                                                     ~ref_:
                                                                       (Author
                                                                        .local
                                                                          "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/0")
                                                                     ();
                                                                   Author.schema
                                                                     ~ref_:
                                                                       (Author
                                                                        .local
                                                                          "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/1")
                                                                     ();
                                                                   Author.schema
                                                                     ~ref_:
                                                                       (Author
                                                                        .local
                                                                          "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/2")
                                                                     ();
                                                                   Author.schema
                                                                     ~ref_:
                                                                       (Author
                                                                        .local
                                                                          "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/3")
                                                                     ();
                                                                   Author.schema
                                                                     ~title:
                                                                       "Handed"
                                                                     ~type_:
                                                                       [
                                                                         Object;
                                                                       ]
                                                                     ~properties:
                                                                       [
                                                                         ( "handed",
                                                                           Author
                                                                           .schema
                                                                             ~description:
                                                                               "The \
                                                                                handed \
                                                                                of \
                                                                                `worker` \
                                                                                it \
                                                                                gives."
                                                                             ~type_:
                                                                               [
                                                                                String;
                                                                               ]
                                                                             ~pattern:
                                                                               "^[a-z][A-Za-z]*$"
                                                                             ()
                                                                         );
                                                                       ]
                                                                     ~required:
                                                                       [
                                                                         "handed";
                                                                       ]
                                                                     ~additional_properties:
                                                                       (Boolean_schema
                                                                          false)
                                                                     ();
                                                                   Author.schema
                                                                     ~title:
                                                                       "Function"
                                                                     ~type_:
                                                                       [
                                                                         Object;
                                                                       ]
                                                                     ~properties:
                                                                       [
                                                                         ( "function",
                                                                           Author
                                                                           .schema
                                                                             ~description:
                                                                               "The \
                                                                                member \
                                                                                beside \
                                                                                it \
                                                                                whose \
                                                                                function \
                                                                                it \
                                                                                gives, \
                                                                                which \
                                                                                takes \
                                                                                and \
                                                                                returns \
                                                                                what \
                                                                                that \
                                                                                member's \
                                                                                does."
                                                                             ~type_:
                                                                               [
                                                                                String;
                                                                               ]
                                                                             ~pattern:
                                                                               "^[a-z][A-Za-z]*$"
                                                                             ()
                                                                         );
                                                                       ]
                                                                     ~required:
                                                                       [
                                                                         "function";
                                                                       ]
                                                                     ~additional_properties:
                                                                       (Boolean_schema
                                                                          false)
                                                                     ();
                                                                   Author.schema
                                                                     ~title:
                                                                       "Stream"
                                                                     ~type_:
                                                                       [
                                                                         Object;
                                                                       ]
                                                                     ~properties:
                                                                       [
                                                                         ( "stream",
                                                                           Author
                                                                           .schema
                                                                             ~ref_:
                                                                               (Author
                                                                                .local
                                                                                "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                                             ~comment:
                                                                               "Each \
                                                                                of \
                                                                                what \
                                                                                it \
                                                                                tells, \
                                                                                as \
                                                                                a \
                                                                                member's \
                                                                                stream \
                                                                                tells \
                                                                                it."
                                                                             ()
                                                                         );
                                                                         ( "refused",
                                                                           Author
                                                                           .schema
                                                                             ~ref_:
                                                                               (Author
                                                                                .local
                                                                                "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema/oneOf/0")
                                                                             ~comment:
                                                                               "What \
                                                                                a \
                                                                                frame \
                                                                                refused \
                                                                                is \
                                                                                given \
                                                                                as, \
                                                                                in \
                                                                                place \
                                                                                of \
                                                                                the \
                                                                                one \
                                                                                it \
                                                                                would \
                                                                                have \
                                                                                been. \
                                                                                Left \
                                                                                out, \
                                                                                the \
                                                                                stream \
                                                                                refuses \
                                                                                nothing."
                                                                             ()
                                                                         );
                                                                       ]
                                                                     ~required:
                                                                       [
                                                                         "stream";
                                                                       ]
                                                                     ~additional_properties:
                                                                       (Boolean_schema
                                                                          false)
                                                                     ();
                                                                   Author.schema
                                                                     ~title:
                                                                       "Items"
                                                                     ~type_:
                                                                       [
                                                                         Object;
                                                                       ]
                                                                     ~properties:
                                                                       [
                                                                         ( "list",
                                                                           Author
                                                                           .schema
                                                                             ~ref_:
                                                                               (Author
                                                                                .local
                                                                                "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                                                                             ~comment:
                                                                               "What \
                                                                                each \
                                                                                item \
                                                                                is, \
                                                                                in \
                                                                                the \
                                                                                SDK's \
                                                                                list."
                                                                             ()
                                                                         );
                                                                       ]
                                                                     ~required:
                                                                       [
                                                                         "list";
                                                                       ]
                                                                     ~additional_properties:
                                                                       (Boolean_schema
                                                                          false)
                                                                     ();
                                                                   Author.schema
                                                                     ~type_:
                                                                       [ Null ]
                                                                     ();
                                                                 ]
                                                               () );
                                                           ( "absent",
                                                             Author.schema
                                                               ~description:
                                                                 "Whether what \
                                                                  it returns \
                                                                  may be \
                                                                  nothing. \
                                                                  Left out, it \
                                                                  is false: a \
                                                                  function \
                                                                  that returns \
                                                                  nothing at \
                                                                  all says so \
                                                                  by its null \
                                                                  returns."
                                                               ~type_:
                                                                 [ Boolean ] ()
                                                           );
                                                         ]
                                                       ~required:
                                                         [
                                                           "parameters";
                                                           "returns";
                                                         ]
                                                       ~additional_properties:
                                                         (Boolean_schema false)
                                                       () );
                                                 ]
                                               ~required:[ "form" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ();
                                           ]
                                         () );
                                   ]
                                 ~required:[ "member"; "gives" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            ~min_items:1 () );
                      ]
                    ~required:[ "handed"; "docs"; "members" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "stateUnits",
             Author.schema ~description:"Each state unit." ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "unit",
                          Author.schema ~description:"The unit."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "docs",
                          Author.schema ~description:"What the unit is."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "made",
                          Author.schema
                            ~description:"What each SDK makes it as."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            ~min_properties:1 () );
                        ( "madeBy",
                          Author.schema
                            ~description:
                              "Each SDK whose public function makes the unit, \
                               where its constructor does not."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            ~min_properties:1 () );
                        ( "typeParameters",
                          Author.schema
                            ~description:
                              "What its maker decides for it, each a type it \
                               is generic over, which its members name as a \
                               typeParameter."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "name",
                                       Author.schema
                                         ~description:
                                           "The type parameter, by its name."
                                         ~type_:[ String ]
                                         ~pattern:"^[A-Z][A-Za-z]*$" () );
                                     ( "docs",
                                       Author.schema ~description:"What it is."
                                         ~type_:[ String ] ~pattern:"\\S" () );
                                   ]
                                 ~required:[ "name"; "docs" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            ~min_items:1 () );
                        ( "members",
                          Author.schema ~description:"Its members."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "member",
                                       Author.schema
                                         ~description:"The member, by its name."
                                         ~type_:[ String ] ~min_length:1 () );
                                     ( "gives",
                                       Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/worker/items/properties/members/items/properties/gives")
                                         () );
                                   ]
                                 ~required:[ "member"; "gives" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            () );
                      ]
                    ~required:[ "unit"; "docs"; "made"; "madeBy"; "members" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "wire",
             Author.schema
               ~description:"The typed bus over a client's transport."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema ~description:"What the bus is."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "made",
                     Author.schema ~description:"What each SDK makes it as."
                       ~type_:[ Object ]
                       ~additional_properties:
                         (Author.schema ~type_:[ String ] ~min_length:1 ())
                       ~min_properties:1 () );
                   ( "members",
                     Author.schema ~description:"Its members." ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "member",
                                  Author.schema
                                    ~description:"The member, by its name."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "gives",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/worker/items/properties/members/items/properties/gives")
                                    () );
                              ]
                            ~required:[ "member"; "gives" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                 ]
               ~required:[ "docs"; "made"; "members" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "storage",
             Author.schema ~description:"Where a client keeps text under a key."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema ~description:"What the storage is."
                       ~type_:[ String ] ~pattern:"\\S" () );
                   ( "made",
                     Author.schema ~description:"What each SDK makes it as."
                       ~type_:[ Object ]
                       ~additional_properties:
                         (Author.schema ~type_:[ String ] ~min_length:1 ())
                       ~min_properties:1 () );
                   ( "members",
                     Author.schema ~description:"Its members." ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "member",
                                  Author.schema
                                    ~description:"The member, by its name."
                                    ~type_:[ String ] ~min_length:1 () );
                              ]
                            ~required:[ "member" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                 ]
               ~required:[ "docs"; "made"; "members" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "modules",
             Author.schema
               ~description:"What each SDK has beside its namespaces."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "module",
                          Author.schema ~description:"The module."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "docs",
                          Author.schema ~description:"What the module is."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "members",
                          Author.schema ~description:"The module's members."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "member",
                                             Author.schema
                                               ~description:
                                                 "The member, as the table \
                                                  spells it."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:[ String_literal "reader" ]
                                               () );
                                         ]
                                       ~required:[ "member"; "kind" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "member",
                                             Author.schema
                                               ~description:
                                                 "The member, as the table \
                                                  spells it."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [ String_literal "function" ]
                                               () );
                                           ( "named",
                                             Author.schema
                                               ~description:
                                                 "Each SDK, with its own name \
                                                  for it."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ String ]
                                                    ~min_length:1 ())
                                               ~min_properties:1 () );
                                         ]
                                       ~required:[ "member"; "kind" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "member",
                                             Author.schema
                                               ~description:
                                                 "The member, as the table \
                                                  spells it."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:[ String_literal "type" ]
                                               () );
                                           ( "named",
                                             Author.schema
                                               ~description:
                                                 "Each SDK, with its own name \
                                                  for it."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ String ]
                                                    ~min_length:1 ())
                                               ~min_properties:1 () );
                                           ( "fieldsNamed",
                                             Author.schema
                                               ~description:
                                                 "Each SDK, with its own name \
                                                  for some fields."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~additional_properties:
                                                      (Author.schema
                                                         ~type_:[ String ]
                                                         ~min_length:1 ())
                                                    ())
                                               ~min_properties:1 () );
                                           ( "fields",
                                             Author.schema
                                               ~description:"The type's fields."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ String ]
                                                    ~min_length:1 ())
                                               ~min_items:1 () );
                                         ]
                                       ~required:[ "member"; "kind" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "member",
                                             Author.schema
                                               ~description:
                                                 "The member, as the table \
                                                  spells it."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [ String_literal "constant" ]
                                               () );
                                           ( "named",
                                             Author.schema
                                               ~description:
                                                 "Each SDK, with its own name \
                                                  for it."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ String ]
                                                    ~min_length:1 ())
                                               ~min_properties:1 () );
                                           ( "names",
                                             Author.schema
                                               ~description:
                                                 "For a constant that is the \
                                                  channels a stream names: the \
                                                  reply channels of each \
                                                  operation of `repliesOf`, \
                                                  then each channel of \
                                                  `channels`, each of \
                                                  definitions/tables/bus/registry.ml."
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "repliesOf",
                                                     Author.schema
                                                       ~description:
                                                         "Each operation, by \
                                                          its request channel, \
                                                          whose reply channels \
                                                          it names."
                                                       ~type_:[ Array ]
                                                       ~items:
                                                         (Author.schema
                                                            ~type_:[ String ]
                                                            ~min_length:1 ())
                                                       ~min_items:1
                                                       ~unique_items:true () );
                                                   ( "channels",
                                                     Author.schema
                                                       ~description:
                                                         "Each other channel \
                                                          it names; none when \
                                                          it names only \
                                                          replies."
                                                       ~type_:[ Array ]
                                                       ~items:
                                                         (Author.schema
                                                            ~type_:[ String ]
                                                            ~min_length:1 ())
                                                       ~unique_items:true () );
                                                 ]
                                               ~required:
                                                 [ "repliesOf"; "channels" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) () );
                                           ( "value",
                                             Author.schema
                                               ~comment:
                                                 "The constant's value, where \
                                                  Protocol states it, which \
                                                  every SDK that has the \
                                                  constant holds: JSON by \
                                                  nature, of whatever type the \
                                                  constant is."
                                               () );
                                         ]
                                       ~required:[ "member"; "kind" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            ~min_items:1 () );
                      ]
                    ~required:[ "module"; "docs"; "members" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "clock",
             Author.schema
               ~description:
                 "What a caller controls of an SDK's time and chance."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "source",
                          Author.schema ~description:"The source."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "docs",
                          Author.schema ~description:"What the source is."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "typeWords",
                          Author.schema
                            ~description:
                              "The words a type of the source is named by."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            ~min_items:1 () );
                        ( "outside",
                          Author.schema
                            ~description:
                              "Each SDK whose caller controls the source from \
                               outside it, with how."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~description:"How."
                                 ~type_:[ String ] ~pattern:"\\S" ())
                            () );
                        ( "takes",
                          Author.schema
                            ~description:
                              "Each SDK, with each public maker that takes the \
                               source and the types it takes it as."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~type_:[ Object ]
                                 ~additional_properties:
                                   (Author.schema ~type_:[ Array ]
                                      ~items:
                                        (Author.schema ~type_:[ String ]
                                           ~min_length:1 ())
                                      ~min_items:1 ())
                                 ())
                            () );
                      ]
                    ~required:
                      [ "source"; "docs"; "typeWords"; "outside"; "takes" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [
           "$comment";
           "shapes";
           "via";
           "fixtures";
           "namespaces";
           "worker";
           "stateUnits";
           "wire";
           "storage";
           "modules";
           "clock";
         ]
       ~additional_properties:(Boolean_schema false) ())
