open Xynolog_protocol_schema

let why =
  Author.schema
    ~ref_:(Author.ref_at Case_table.v "/properties/cases/items/properties/why")
    ()

let v =
  Author.table_schema "text" "unpack-cases"
    (Author.schema
       ~description:
         "definitions/tables/text/unpack_cases.ml: what the bytes of an \
          anchored text unpack to, and the bytes that are refused."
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
                        Author.schema ~title:"Unpacked"
                          ~description:"Bytes that unpack." ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ( "packed",
                                Author.schema
                                  ~description:
                                    "The text whose UTF-8 bytes are the \
                                     anchored text's."
                                  ~type_:[ String ] () );
                              ( "unpacked",
                                Author.schema
                                  ~ref_:(Author.ref Extraction_outcome.v)
                                  ~description:"What they unpack to." () );
                            ]
                          ~required:[ "why"; "packed"; "unpacked" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:"Bytes refused." ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ( "packed",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/packed")
                                  () );
                              ( "refused",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                            ]
                          ~required:[ "why"; "packed"; "refused" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
