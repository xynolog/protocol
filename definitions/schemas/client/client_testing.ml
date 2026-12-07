open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "testing"
    (Author.schema
       ~description:
         "definitions/tables/client/testing.ml: the testing kit every SDK \
          ships."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "faultActions",
             Author.schema
               ~description:"What a faulty transport does to a request."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The fault's type's name."
                            ~type_:[ String ] ~pattern:"^[A-Z][A-Za-z]*$" () );
                        ( "kind",
                          Author.schema
                            ~description:
                              "The word that names the fault in a request log."
                            ~type_:[ String ] ~pattern:"^[a-z]+(-[a-z]+)*$" ()
                        );
                        ( "docs",
                          Author.schema ~description:"What it is, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "holds",
                          Author.schema
                            ~description:
                              "The whole numbers the fault carries, by name."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~pattern:"^[a-z][A-Za-z]*$" ())
                            ~unique_items:true () );
                      ]
                    ~required:[ "name"; "kind"; "docs"; "holds" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "delayMs",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema ~description:"What it is, in prose."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "minimum",
                     Author.schema
                       ~description:"The fewest milliseconds a drawn delay is."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                   ( "maximum",
                     Author.schema
                       ~description:"The most milliseconds a drawn delay is."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "docs"; "minimum"; "maximum" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "scheduleLength",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema ~description:"What it is, in prose."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "minimum",
                     Author.schema
                       ~description:"The fewest faults a drawn schedule is of."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "maximum",
                     Author.schema
                       ~description:"The most faults a drawn schedule is of."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "docs"; "minimum"; "maximum" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "slack",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema ~description:"What it is, in prose."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "times",
                     Author.schema
                       ~description:
                         "How many times its reckoned bound a case is given."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "docs"; "times" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "deliveryOps",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "docs",
                     Author.schema ~description:"What it is, in prose."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "ops",
                     Author.schema
                       ~description:"The steps an interleaving is of."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ String ] ~pattern:"^[a-z]+$" ())
                       ~min_items:1 ~unique_items:true () );
                 ]
               ~required:[ "docs"; "ops" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "records",
             Author.schema ~description:"The kit's records." ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The record's type's name."
                            ~type_:[ String ] ~pattern:"^[A-Z][A-Za-z]*$" () );
                        ( "docs",
                          Author.schema ~description:"What it is, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "members",
                          Author.schema
                            ~description:
                              "The record's members, named as \
                               definitions/tables/client/surface.ml names \
                               members."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~pattern:"^[a-z][A-Za-z]*$" ())
                            ~min_items:1 ~unique_items:true () );
                      ]
                    ~required:[ "name"; "docs"; "members" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [
           "$comment";
           "faultActions";
           "delayMs";
           "scheduleLength";
           "slack";
           "deliveryOps";
           "records";
         ]
       ~additional_properties:(Boolean_schema false) ())
