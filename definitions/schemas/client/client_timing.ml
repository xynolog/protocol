open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "timing"
    (Author.schema
       ~description:
         "definitions/tables/client/timing.ml: the timings every Xynolog \
          client keeps."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "timing",
             Author.schema ~description:"Each timing." ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~description:
                              "The timing's name: a duration's ends in Ms, a \
                               retry budget's in Retry, a count's in Count."
                            ~type_:[ String ]
                            ~pattern:"^[a-z][A-Za-z]*(Ms|Retry|Count)$" () );
                        ( "value",
                          Author.schema
                            ~one_of:
                              [
                                Author.schema
                                  ~description:
                                    "A duration in milliseconds, or a count."
                                  ~type_:[ Integer ] ~minimum:1.
                                  ~maximum:9007199254740991. ();
                                Author.schema
                                  ~ref_:(Author.ref Retry_budget.v)
                                  ();
                              ]
                            () );
                        ( "record",
                          Author.schema
                            ~description:
                              "The record a caller may override it in: \
                               `client` is the client's own timing record, \
                               `transport` the transport's. A row states this \
                               or `member`, not both; with neither, the timing \
                               is fixed: every client keeps it."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "client";
                                String_literal "transport";
                              ]
                            () );
                        ( "member",
                          Author.schema
                            ~description:
                              "Where a caller may override it otherwise, as \
                               `Owner.member`: a member of the client type \
                               Owner (definitions/schemas/client/types), or a \
                               parameter of a state unit or of a function \
                               definitions/tables/client/surface.ml lists."
                            ~type_:[ String ]
                            ~pattern:"^[A-Za-z][A-Za-z]*\\.[a-z][A-Za-z]*$" ()
                        );
                        ( "docs",
                          Author.schema ~description:"What it is, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "value"; "docs" ]
                    ~additional_properties:(Boolean_schema false)
                    ~not_:(Author.schema ~required:[ "record"; "member" ] ())
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "timing" ]
       ~additional_properties:(Boolean_schema false) ())
