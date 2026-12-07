open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "gateway-url-cases"
    (Author.schema
       ~description:
         "definitions/tables/session/gateway_url_cases.ml: an HTTP endpoint, \
          and the origin a client reaches its gateway at."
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
                        ( "endpoint",
                          Author.schema ~ref_:(Author.ref Http_endpoint.v) () );
                        ( "origin",
                          Author.schema
                            ~description:
                              "The gateway's origin, or null when the host is \
                               refused."
                            ~type_:[ String; Null ] () );
                      ]
                    ~required:[ "why"; "endpoint"; "origin" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
