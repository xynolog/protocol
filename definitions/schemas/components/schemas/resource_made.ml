open Xynolog_protocol_schema

let v =
  Author.component "ResourceMade"
    (Author.schema ~description:"What a job made that makes a resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource." () );
           ( "resourceName",
             Author.schema ~description:"What it is called." ~type_:[ String ]
               () );
         ]
       ~required:[ "resourceId"; "resourceName" ]
       ~additional_properties:(Boolean_schema false) ())
