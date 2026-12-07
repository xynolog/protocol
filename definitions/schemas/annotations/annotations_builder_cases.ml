open Xynolog_protocol_schema

let v =
  Author.table_schema "annotations" "builder-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/builder_cases.ml: the annotation a \
          worker builds of a span of a text or a PDF, or of a resource as a \
          whole, or why it refuses the span."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "unstated",
             Author.schema
               ~description:
                 "The members every built annotation has and no case can \
                  state, for `cases` and for `resources`."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "cases",
                     Author.schema ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ String ]
                            ~pattern:"^[a-z][A-Za-z]*$" ())
                       ~min_items:1 ~unique_items:true () );
                   ( "resources",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/unstated/properties/cases")
                       () );
                 ]
               ~required:[ "cases"; "resources" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "builders",
             Author.schema
               ~description:
                 "What builds an annotation, each by the name every SDK spells \
                  in its own convention."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ] ~pattern:"^[a-z][A-Za-z]*$" ())
               ~min_items:1 ~unique_items:true () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"TextBuilt"
                          ~description:"A span of a text, built."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "text",
                                Author.schema
                                  ~description:"The resource's text."
                                  ~type_:[ String ] () );
                              ( "resourceId",
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  () );
                              ( "generator",
                                Author.schema
                                  ~description:
                                    "What made the annotation, as a worker \
                                     states it: AgentSoftware's members, and \
                                     no `name`, which is the agent's profile \
                                     (WORKER-SERVICE.md G4)."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "@type",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Agent_software.v
                                               "/properties/@type")
                                          () );
                                      ( "@id",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Agent_software.v
                                               "/properties/@id")
                                          () );
                                      ( "provider",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Agent_software.v
                                               "/properties/provider")
                                          () );
                                      ( "model",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Agent_software.v
                                               "/properties/model")
                                          () );
                                      ( "parameters",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Agent_software.v
                                               "/properties/parameters")
                                          () );
                                    ]
                                  ~required:[ "@type" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "motivation",
                                Author.schema ~ref_:(Author.ref Motivation.v) ()
                              );
                              ( "span",
                                Author.schema ~ref_:(Author.ref Text_span.v) ()
                              );
                              ( "body",
                                Author.schema
                                  ~ref_:(Author.ref Annotation_bodies.v)
                                  () );
                              ( "annotation",
                                Author.schema
                                  ~comment:
                                    "The annotation built, whole, but for the \
                                     members `unstated` names: JSON, as it is \
                                     given."
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "text";
                              "resourceId";
                              "generator";
                              "motivation";
                              "span";
                              "annotation";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"TextRefused"
                          ~description:
                            "A span of a text, refused: the refusal is a \
                             span-refusal code of \
                             definitions/tables/errors/codes.ml."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "text",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/text")
                                  () );
                              ( "resourceId",
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  () );
                              ( "generator",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/generator")
                                  () );
                              ( "motivation",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/motivation")
                                  () );
                              ( "span",
                                Author.schema
                                  ~description:
                                    "A span as it is given, which may be no \
                                     TextSpan: its offsets are what is \
                                     refused, where the refusal is \
                                     span-out-of-range."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "start",
                                        Author.schema
                                          ~description:
                                            "Where the span is said to start, \
                                             which need not be a whole number \
                                             from 0."
                                          ~type_:[ Number ] () );
                                      ( "end",
                                        Author.schema
                                          ~description:
                                            "Where it is said to end, which \
                                             need not be a whole number, nor \
                                             at or after its start."
                                          ~type_:[ Number ] () );
                                      ( "exact",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Quoted_text.v
                                               "/$defs/Members/properties/exact")
                                          () );
                                      ( "prefix",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Quoted_text.v
                                               "/$defs/Members/properties/prefix")
                                          () );
                                      ( "suffix",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Quoted_text.v
                                               "/$defs/Members/properties/suffix")
                                          () );
                                    ]
                                  ~required:[ "start"; "end"; "exact" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "body",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/body")
                                  () );
                              ( "refused",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Errors_codes.v
                                       "/properties/job/properties/codes/items/properties/code")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "text";
                              "resourceId";
                              "generator";
                              "motivation";
                              "span";
                              "refused";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"PdfBuilt"
                          ~description:"A span of a PDF, built."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "anchored",
                                Author.schema
                                  ~ref_:(Author.ref Anchored_text.v)
                                  () );
                              ( "resourceId",
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  () );
                              ( "generator",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/generator")
                                  () );
                              ( "motivation",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/motivation")
                                  () );
                              ( "span",
                                Author.schema ~ref_:(Author.ref Text_span.v) ()
                              );
                              ( "body",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/body")
                                  () );
                              ( "annotation",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/annotation")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "anchored";
                              "resourceId";
                              "generator";
                              "motivation";
                              "span";
                              "annotation";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"PdfRefused"
                          ~description:"A span of a PDF, refused."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "anchored",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/2/properties/anchored")
                                  () );
                              ( "resourceId",
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  () );
                              ( "generator",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/generator")
                                  () );
                              ( "motivation",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/motivation")
                                  () );
                              ( "span",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/span")
                                  () );
                              ( "body",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/body")
                                  () );
                              ( "refused",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/refused")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "anchored";
                              "resourceId";
                              "generator";
                              "motivation";
                              "span";
                              "refused";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
           ( "resources",
             Author.schema ~description:"Annotations of a resource as a whole."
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
                        ( "resourceId",
                          Author.schema ~ref_:(Author.ref Resource_id.v) () );
                        ( "motivation",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/cases/items/oneOf/0/properties/motivation")
                            () );
                        ( "generator",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/cases/items/oneOf/0/properties/generator")
                            () );
                        ( "body",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/cases/items/oneOf/0/properties/body")
                            () );
                        ( "annotation",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/cases/items/oneOf/0/properties/annotation")
                            () );
                      ]
                    ~required:
                      [ "why"; "resourceId"; "motivation"; "annotation" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "unstated"; "builders"; "cases"; "resources" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
