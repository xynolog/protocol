open Xynolog_protocol_schema

let v =
  Author.table_schema "resources" "reader-cases"
    (Author.schema
       ~description:
         "definitions/tables/resources/reader_cases.ml: what the readers of a \
          resource's description answer of it, or the first fault a resource \
          the schema does not allow is refused for."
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
                        Author.schema ~title:"Read"
                          ~description:
                            "A resource the readers read: its primary \
                             representation and media type, absent where it \
                             has no representation, and its entity types."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "resource",
                                Author.schema
                                  ~ref_:(Author.ref Resource_descriptor.v)
                                  () );
                              ( "primaryRepresentation",
                                Author.schema
                                  ~ref_:(Author.ref Representation.v)
                                  () );
                              ( "primaryMediaType",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Representation.v
                                       "/properties/mediaType")
                                  () );
                              ( "entityTypes",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Resource_descriptor.v
                                       "/properties/entityTypes")
                                  () );
                            ]
                          ~required:[ "why"; "resource"; "entityTypes" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:"A resource refused for its first fault."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "resource",
                                Author.schema
                                  ~comment:
                                    "A resource the ResourceDescriptor schema \
                                     does not allow: JSON, as it is given."
                                  () );
                              ( "refused",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                              ( "member",
                                Author.schema
                                  ~description:
                                    "The way to the first fault: the names of \
                                     the members it is within, and its own, \
                                     joined by dots."
                                  ~type_:[ String ]
                                  ~pattern:"^@?[A-Za-z]+(\\.@?[A-Za-z]+)*$" ()
                              );
                              ( "reason",
                                Author.schema
                                  ~description:
                                    "`lacks`: the resource does not carry the \
                                     member, or it holds null where it may \
                                     not; `malformed`: the member is not what \
                                     its schema allows."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "lacks";
                                      String_literal "malformed";
                                    ]
                                  () );
                            ]
                          ~required:
                            [ "why"; "resource"; "refused"; "member"; "reason" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
