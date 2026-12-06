open Xynolog_protocol_schema

let v =
  Author.component "BrowseProfilesRequest"
    (Author.schema
       ~description:
         "Request for the profiles of some principals: the DIDs a reply \
          mentions. Bounded by the question: a reader that has more asks in \
          parts."
       ~type_:[ Object ]
       ~properties:
         [
           ( "dids",
             Author.schema ~description:"The principals asked after."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref User_id.v) ())
               ~min_items:1 ~max_items:500 ~unique_items:true () );
         ]
       ~required:[ "dids" ] ~additional_properties:(Boolean_schema false) ())
