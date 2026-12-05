open Schema

let prose description =
  Author.schema ~type_:[ String ] ~pattern:"\\S" ~description ()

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
           ("$comment", prose "The rule the table states, in prose.");
           ( "cases",
             Author.schema ~type_:[ Array ] ~min_items:1
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [ ("why", prose "What the case shows, in prose.") ]
                    ())
               ~description:
                 "The cases, when the table states its rule case by case. The \
                  table's own schema states what a case is, and states a \
                  case's `why` as this one."
               () );
         ]
       ~required:[ "$comment" ] ())
