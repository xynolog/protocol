open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "followed"
    (Author.schema
       ~description:
         "definitions/tables/librarian/followed.ml: the signals a Librarian \
          follows."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "signals",
             Author.schema ~description:"Each signal the Librarian follows."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "A channel of definitions/tables/bus/registry.ml that is \
                       no recorded event, by its name."
                    ~type_:[ String ] ~pattern:"^[a-z]+:[a-z]+(-[a-z]+)*$" ())
               ~min_items:1 ~unique_items:true () );
         ]
       ~required:[ "$comment"; "signals" ]
       ~additional_properties:(Boolean_schema false) ())
