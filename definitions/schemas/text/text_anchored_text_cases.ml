open Xynolog_protocol_schema

let why =
  Author.schema
    ~ref_:(Author.ref_at Case_table.v "/properties/cases/items/properties/why")
    ()

let resource =
  Author.schema
    ~ref_:(Author.ref Resource_descriptor.v)
    ~description:"The resource, as its descriptor is read." ()

let v =
  Author.table_schema "text" "anchored-text-cases"
    (Author.schema
       ~description:
         "definitions/tables/text/anchored_text_cases.ml: which anchored text \
          a reader of a resource takes, or why it takes none."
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
                        Author.schema ~title:"Taken"
                          ~description:"A resource whose text is there."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ("resource", resource);
                              ( "taken",
                                Author.schema
                                  ~description:
                                    "The checksum its bytes are read by."
                                  ~type_:[ String ]
                                  ~pattern:("^" ^ Representation.checksum ^ "$")
                                  () );
                            ]
                          ~required:[ "why"; "resource"; "taken" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Absent"
                          ~description:"A resource with none to take."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ("resource", resource);
                              ( "absent",
                                Author.schema
                                  ~description:
                                    "The `kind` of the answer: `not-yet`, \
                                     nobody has added one read from the \
                                     display's present bytes; `no-map`, the \
                                     resource has none, and will have none \
                                     while its display is of this type."
                                  ~type_:[ String ]
                                  ~enum:
                                    (List.map
                                       (fun kind -> Schema.String_literal kind)
                                       Anchored_text_absent.kinds)
                                  () );
                            ]
                          ~required:[ "why"; "resource"; "absent" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
