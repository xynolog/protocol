open Xynolog_protocol_schema

let v =
  Author.component "JobWorkersRequest"
    (Author.schema ~description:"Asks who takes jobs here, and which."
       ~type_:[ Object ] ~properties:[]
       ~additional_properties:(Boolean_schema false) ())
