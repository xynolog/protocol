open Xynolog_protocol_schema

let v =
  Author.table_schema "control" "methods"
    (Author.schema
       ~description:
         "definitions/tables/control/methods.ml: the control API's methods and \
          notifications, and the schemas each names."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "apiVersion",
             Author.schema ~description:"A schema of control/, by its $id."
               ~type_:[ String ]
               ~pattern:"^https://xynolog\\.org/protocol/[A-Z][A-Za-z]*\\.json$"
               () );
           ( "errorData",
             Author.schema ~ref_:(Author.local "/properties/apiVersion") () );
           ( "methods",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The method's name."
                            ~type_:[ String ]
                            ~pattern:"^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)+$" ()
                        );
                        ( "params",
                          Author.schema
                            ~ref_:(Author.local "/properties/apiVersion")
                            () );
                        ( "result",
                          Author.schema
                            ~ref_:(Author.local "/properties/apiVersion")
                            () );
                        ( "exclusive",
                          Author.schema
                            ~description:
                              "Whether a request waits for its turn, and holds \
                               every other exclusive request off while it has \
                               it."
                            ~type_:[ Boolean ] () );
                        ( "givesUpTurn",
                          Author.schema
                            ~description:
                              "Whether an exclusive request gives up its turn \
                               before it is answered. One that doesn't holds \
                               it until its operation ends."
                            ~type_:[ Boolean ] () );
                        ( "sends",
                          Author.schema
                            ~description:
                              "Every notification a request of the method may \
                               send."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.local
                                      "/properties/notifications/items/properties/name")
                                 ())
                            ~unique_items:true () );
                        ( "docs",
                          Author.schema ~description:"What the method does."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:
                      [
                        "name";
                        "params";
                        "result";
                        "exclusive";
                        "givesUpTurn";
                        "sends";
                        "docs";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "notifications",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"A notification's name."
                            ~type_:[ String ]
                            ~pattern:"^notifications/[a-z][A-Za-z]*$" () );
                        ( "from",
                          Author.schema
                            ~ref_:(Author.ref Control_sender.v)
                            ~description:"Which side sends it." () );
                        ( "params",
                          Author.schema
                            ~ref_:(Author.local "/properties/apiVersion")
                            () );
                        ( "docs",
                          Author.schema ~description:"What it says."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "from"; "params"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [ "$comment"; "apiVersion"; "errorData"; "methods"; "notifications" ]
       ~additional_properties:(Boolean_schema false) ())
