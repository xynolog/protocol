open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "shape-cases"
    (Author.schema
       ~description:
         "definitions/tables/client/shape_cases.ml: what every SDK's reading \
          of a value finds of it, as a value of a schema Protocol states."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"ShapeAccepted"
                          ~description:"A value that is read." ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "schema",
                                Author.schema
                                  ~description:
                                    "The schema the value is read as: the stem \
                                     of its file under specs/src."
                                  ~type_:[ String ]
                                  ~pattern:"^[A-Z][A-Za-z0-9]*$" () );
                              ( "value",
                                Author.schema
                                  ~comment:
                                    "The value read: JSON, as it is given."
                                  () );
                            ]
                          ~required:[ "why"; "schema"; "value" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"ShapeRefused"
                          ~description:
                            "A value that is refused, for its first fault."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "schema",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/schema")
                                  () );
                              ( "value",
                                Author.schema
                                  ~comment:
                                    "The value refused: JSON, as it is given."
                                  () );
                              ( "refused",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                              ( "member",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Fault.v "/properties/member")
                                  ~description:
                                    "The first fault's way from the value: the \
                                     names of the members it is within, and \
                                     its own, joined by dots; empty for the \
                                     value itself."
                                  () );
                              ( "reason",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Fault.v "/properties/reason")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "schema";
                              "value";
                              "refused";
                              "member";
                              "reason";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
