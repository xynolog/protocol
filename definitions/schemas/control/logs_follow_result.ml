open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "LogsFollowResult"
    (Author.schema ~title:"LogsFollowResult"
       ~description:
         "A follow whose every source ended on its own. A follow the client \
          cancels is answered with control.cancelled."
       ~type_:[ Object ]
       ~properties:
         [
           ( "services",
             Author.schema
               ~description:"The roles whose containers were followed."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Service_role.v) ())
               () );
         ]
       ~required:[ "services" ] ~additional_properties:(Boolean_schema false) ())
