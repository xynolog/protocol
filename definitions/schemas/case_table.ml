open Xynolog_protocol_schema

let v =
  Author.schema_file "" "CaseTable"
    (Author.schema
       ~description:
         "What every case table carries beside its cases (specs/README.md, \
          \"Case tables\"): the rule it states. A case table's schema extends \
          this one through `allOf` and admits each of its properties."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema ~description:"The rule the table states, in prose."
               ~type_:[ String ] ~pattern:"\\S" () );
           ( "cases",
             Author.schema
               ~description:
                 "The cases, when the table states its rule case by case. The \
                  table's own schema states what a case is, and states a \
                  case's `why` as this one."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~description:"What the case shows, in prose."
                            ~type_:[ String ] ~pattern:"\\S" () );
                      ]
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment" ] ())
