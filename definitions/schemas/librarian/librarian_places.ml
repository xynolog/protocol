open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "places"
    (Author.schema
       ~description:
         "definitions/tables/librarian/places.ml: how many requests of one \
          channel a Librarian answers at once, and how many wait."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "requests",
             Author.schema
               ~description:
                 "Each request the two bounds are of: each has places of its \
                  own."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "A channel of definitions/tables/bus/registry.ml, by its \
                       name."
                    ~type_:[ String ] ~pattern:"^[a-z]+:[a-z]+(-[a-z]+)*$" ())
               ~min_items:1 ~unique_items:true () );
           ( "atOnce",
             Author.schema
               ~description:
                 "How many requests of one channel are answered at once, at \
                  most."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "waiting",
             Author.schema
               ~description:
                 "How many requests of one channel wait, at most, beside those \
                  being answered."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "$comment"; "requests"; "atOnce"; "waiting" ]
       ~additional_properties:(Boolean_schema false) ())
