open Xynolog_protocol_schema

let v =
  Author.table_schema "annotations" "id-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/id_cases.ml: what an annotation a \
          worker makes is, and the id derived from it."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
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
                          Author.schema ~ref_:(Author.ref Motivation.v) () );
                        ( "anchor",
                          Author.schema
                            ~description:
                              "Where on the resource the annotation is, as a \
                               builder makes it; the empty string for the \
                               resource as a whole."
                            ~type_:[ String ] () );
                        ( "body",
                          Author.schema
                            ~comment:
                              "The annotation's body or bodies, as JSON: every \
                               member goes into the id, those no body schema \
                               states among them."
                            () );
                        ( "id",
                          Author.schema ~ref_:(Author.ref Annotation_id.v) () );
                      ]
                    ~required:
                      [ "why"; "resourceId"; "motivation"; "anchor"; "id" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
