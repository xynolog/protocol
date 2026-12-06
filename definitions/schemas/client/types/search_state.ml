open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "SearchState"
    (Author.schema ~title:"SearchState"
       ~description:
         "A search pipeline's state: the results of the last query answered, \
          and whether a query is still on its way. What a result is, R, is the \
          search's source's."
       ~type_:[ Object ]
       ~properties:
         [
           ( "results",
             Author.schema
               ~description:
                 "The last answered query's results, as its source gives them."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_parameter:"R" ())
               () );
           ( "isSearching",
             Author.schema ~description:"Whether a query is on its way."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "results"; "isSearching" ]
       ~additional_properties:(Boolean_schema false) ~type_parameters:[ "R" ] ())
