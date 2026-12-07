open Xynolog_protocol_schema

let v =
  Author.table_schema "mcp" "tools"
    (Author.schema
       ~description:
         "definitions/tables/mcp/tools.ml: the tools `xynolog mcp` serves, \
          each with the client methods it calls and its arguments and result \
          by where the spec states them, and every client method no tool \
          calls."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "kb",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~description:
                 "The argument added to every tool that calls a client method: \
                  which knowledge base the call is for."
               () );
           ( "tools",
             Author.schema
               ~description:"Each tool, in the order tools/list gives them."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~description:
                              "The tool's name, as tools/list gives it."
                            ~type_:[ String ] ~pattern:"^[a-z][a-z_]*[a-z]$" ()
                        );
                        ( "title",
                          Author.schema
                            ~description:
                              "The tool's title, and its annotations' title."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "description",
                          Author.schema
                            ~description:"What the tool does, for a model."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "calls",
                          Author.schema
                            ~description:
                              "The client methods the tool calls. A tool that \
                               calls none takes no kb."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A method of \
                                    definitions/tables/client/surface.ml, as \
                                    <namespace>.<method>."
                                 ~type_:[ String ]
                                 ~pattern:"^[a-z][A-Za-z]*\\.[a-z][A-Za-z]*$" ())
                            ~unique_items:true () );
                        ( "readOnly",
                          Author.schema
                            ~description:
                              "The tool changes nothing: its readOnlyHint. \
                               Absent, it may."
                            ~type_:[ Boolean ] ~const:(Bool_literal true) () );
                        ( "destructive",
                          Author.schema
                            ~description:
                              "The tool may destroy what it changes: its \
                               destructiveHint. Absent, it does not."
                            ~type_:[ Boolean ] ~const:(Bool_literal true) () );
                        ( "arguments",
                          Author.schema
                            ~description:"The tool's arguments, besides kb."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema ~title:"ArgumentMember"
                                       ~description:
                                         "A member of a component, required \
                                          when the component requires it, \
                                          unless optional says why the tool \
                                          leaves it out."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "from",
                                             Author.schema
                                               ~description:"The component."
                                               ~type_:[ String ]
                                               ~pattern:"^[A-Z][A-Za-z0-9]*$" ()
                                           );
                                           ( "member",
                                             Author.schema
                                               ~description:
                                                 "A property of the component, \
                                                  by its name."
                                               ~type_:[ String ]
                                               ~pattern:
                                                 "^[A-Za-z@$][A-Za-z0-9]*$"
                                               () );
                                           ( "optional",
                                             Author.schema
                                               ~description:
                                                 "Why the tool leaves out a \
                                                  member the component \
                                                  requires."
                                               ~type_:[ String ] ~pattern:"\\S"
                                               () );
                                         ]
                                       ~required:[ "from"; "member" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Component"
                                       ~description:
                                         "A whole component, by the argument's \
                                          own name."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "name",
                                             Author.schema
                                               ~description:
                                                 "The argument's name."
                                               ~type_:[ String ]
                                               ~pattern:"^[a-z][A-Za-z]*$" () );
                                           ( "required",
                                             Author.schema
                                               ~description:
                                                 "Whether the tool requires it."
                                               ~type_:[ Boolean ] () );
                                           ( "schema",
                                             Author.schema
                                               ~description:"The component."
                                               ~type_:[ String ]
                                               ~pattern:"^[A-Z][A-Za-z0-9]*$" ()
                                           );
                                         ]
                                       ~required:
                                         [ "name"; "required"; "schema" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"ComponentList"
                                       ~description:
                                         "A list of a component, or of a \
                                          member of one, by the argument's own \
                                          name."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "name",
                                             Author.schema
                                               ~description:
                                                 "The argument's name."
                                               ~type_:[ String ]
                                               ~pattern:"^[a-z][A-Za-z]*$" () );
                                           ( "required",
                                             Author.schema
                                               ~description:
                                                 "Whether the tool requires it."
                                               ~type_:[ Boolean ] () );
                                           ( "listOf",
                                             Author.schema
                                               ~description:
                                                 "A list of a component, or of \
                                                  a member of one."
                                               ~one_of:
                                                 [
                                                   Author.schema
                                                     ~description:
                                                       "A schema of \
                                                        components/schemas, by \
                                                        its file's stem."
                                                     ~type_:[ String ] ();
                                                   Author.schema
                                                     ~title:"ListOfMember"
                                                     ~description:
                                                       "A member of a \
                                                        component."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "from",
                                                           Author.schema
                                                             ~description:
                                                               "The component."
                                                             ~type_:[ String ]
                                                             ~pattern:
                                                               "^[A-Z][A-Za-z0-9]*$"
                                                             () );
                                                         ( "member",
                                                           Author.schema
                                                             ~description:
                                                               "A property of \
                                                                the component, \
                                                                by its name."
                                                             ~type_:[ String ]
                                                             ~pattern:
                                                               "^[A-Za-z@$][A-Za-z0-9]*$"
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "from"; "member" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                 ]
                                               () );
                                         ]
                                       ~required:
                                         [ "name"; "required"; "listOf" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Own"
                                       ~description:
                                         "An argument of the tool's own, by \
                                          its name."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "name",
                                             Author.schema
                                               ~description:
                                                 "The argument's name."
                                               ~type_:[ String ]
                                               ~pattern:"^[a-z][A-Za-z]*$" () );
                                           ( "required",
                                             Author.schema
                                               ~description:
                                                 "Whether the tool requires it."
                                               ~type_:[ Boolean ] () );
                                           ( "own",
                                             Author.schema
                                               ~ref_:(Author.ref Json_schema.v)
                                               ~description:
                                                 "The MCP layer's own schema, \
                                                  not the spec's."
                                               () );
                                         ]
                                       ~required:[ "name"; "required"; "own" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            () );
                        ( "result",
                          Author.schema
                            ~description:
                              "The tool's structured result. A tool with none \
                               answers in text alone."
                            ~one_of:
                              [
                                Author.schema ~title:"Whole"
                                  ~description:"A whole component."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "component",
                                        Author.schema
                                          ~description:"The component."
                                          ~type_:[ String ]
                                          ~pattern:"^[A-Z][A-Za-z0-9]*$" () );
                                    ]
                                  ~required:[ "component" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Members"
                                  ~description:"An object of members, by name."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "members",
                                        Author.schema
                                          ~description:
                                            "Each member, by its name."
                                          ~type_:[ Object ]
                                          ~additional_properties:
                                            (Author.schema
                                               ~one_of:
                                                 [
                                                   Author.schema
                                                     ~title:"ResultMember"
                                                     ~description:
                                                       "A member of a \
                                                        component."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "from",
                                                           Author.schema
                                                             ~description:
                                                               "The component."
                                                             ~type_:[ String ]
                                                             ~pattern:
                                                               "^[A-Z][A-Za-z0-9]*$"
                                                             () );
                                                         ( "member",
                                                           Author.schema
                                                             ~description:
                                                               "A property of \
                                                                the component, \
                                                                by its name."
                                                             ~type_:[ String ]
                                                             ~pattern:
                                                               "^[A-Za-z@$][A-Za-z0-9]*$"
                                                             () );
                                                         ( "required",
                                                           Author.schema
                                                             ~description:
                                                               "Whether the \
                                                                tool requires \
                                                                it."
                                                             ~type_:[ Boolean ]
                                                             () );
                                                       ]
                                                     ~required:
                                                       [
                                                         "from";
                                                         "member";
                                                         "required";
                                                       ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                   Author.schema
                                                     ~title:"ResultComponent"
                                                     ~description:
                                                       "A whole component."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "required",
                                                           Author.schema
                                                             ~description:
                                                               "Whether the \
                                                                tool requires \
                                                                it."
                                                             ~type_:[ Boolean ]
                                                             () );
                                                         ( "schema",
                                                           Author.schema
                                                             ~description:
                                                               "The component."
                                                             ~type_:[ String ]
                                                             ~pattern:
                                                               "^[A-Z][A-Za-z0-9]*$"
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "required"; "schema" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                   Author.schema
                                                     ~title:
                                                       "ResultComponentList"
                                                     ~description:
                                                       "A list of a component, \
                                                        or of a member of one."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "required",
                                                           Author.schema
                                                             ~description:
                                                               "Whether the \
                                                                tool requires \
                                                                it."
                                                             ~type_:[ Boolean ]
                                                             () );
                                                         ( "listOf",
                                                           Author.schema
                                                             ~description:
                                                               "A list of a \
                                                                component, or \
                                                                of a member of \
                                                                one."
                                                             ~one_of:
                                                               [
                                                                 Author.schema
                                                                   ~description:
                                                                     "A schema \
                                                                      of \
                                                                      components/schemas, \
                                                                      by its \
                                                                      file's \
                                                                      stem."
                                                                   ~type_:
                                                                     [ String ]
                                                                   ();
                                                                 Author.schema
                                                                   ~title:
                                                                     "ListOfMember"
                                                                   ~description:
                                                                     "A member \
                                                                      of a \
                                                                      component."
                                                                   ~type_:
                                                                     [ Object ]
                                                                   ~properties:
                                                                     [
                                                                       ( "from",
                                                                         Author
                                                                         .schema
                                                                           ~description:
                                                                             "The \
                                                                              component."
                                                                           ~type_:
                                                                             [
                                                                               String;
                                                                             ]
                                                                           ~pattern:
                                                                             "^[A-Z][A-Za-z0-9]*$"
                                                                           () );
                                                                       ( "member",
                                                                         Author
                                                                         .schema
                                                                           ~description:
                                                                             "A \
                                                                              property \
                                                                              of \
                                                                              the \
                                                                              component, \
                                                                              by \
                                                                              its \
                                                                              name."
                                                                           ~type_:
                                                                             [
                                                                               String;
                                                                             ]
                                                                           ~pattern:
                                                                             "^[A-Za-z@$][A-Za-z0-9]*$"
                                                                           () );
                                                                     ]
                                                                   ~required:
                                                                     [
                                                                       "from";
                                                                       "member";
                                                                     ]
                                                                   ~additional_properties:
                                                                     (Boolean_schema
                                                                        false)
                                                                   ();
                                                               ]
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "required"; "listOf" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                   Author.schema
                                                     ~title:"ResultOwn"
                                                     ~description:
                                                       "A member of the tool's \
                                                        own."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "required",
                                                           Author.schema
                                                             ~description:
                                                               "Whether the \
                                                                tool requires \
                                                                it."
                                                             ~type_:[ Boolean ]
                                                             () );
                                                         ( "own",
                                                           Author.schema
                                                             ~ref_:
                                                               (Author.ref
                                                                  Json_schema.v)
                                                             ~description:
                                                               "The MCP \
                                                                layer's own \
                                                                schema, not \
                                                                the spec's."
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "required"; "own" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                 ]
                                               ())
                                          ~property_names:
                                            (Author.schema ~type_:[ String ]
                                               ~pattern:"^[a-z][A-Za-z]*$" ())
                                          () );
                                    ]
                                  ~required:[ "members" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                      ]
                    ~required:
                      [ "name"; "title"; "description"; "calls"; "arguments" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "leftOut",
             Author.schema
               ~description:
                 "Every client method no tool calls, by <namespace>.<method>, \
                  with why."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~type_:[ String ] ~pattern:"\\S" ())
               ~property_names:
                 (Author.schema ~type_:[ String ]
                    ~pattern:"^[a-z][A-Za-z]*\\.[a-z][A-Za-z]*$" ())
               () );
         ]
       ~required:[ "$comment"; "kb"; "tools"; "leftOut" ]
       ~additional_properties:(Boolean_schema false) ())
