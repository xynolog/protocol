open Xynolog_protocol_schema

let v =
  Author.component "AnchoredTextMade"
    (Author.schema
       ~description:"What a job made that makes a resource's anchored text."
       ~type_:[ Object ]
       ~properties:
         [
           ( "anchoredText",
             Author.schema
               ~description:
                 "The checksum of the text that was added for the job, or of \
                  the decline that says there is none, whatever became of it \
                  since."
               ~type_:[ String ] ~pattern:"^[0-9a-f]{64}$" () );
         ]
       ~required:[ "anchoredText" ]
       ~additional_properties:(Boolean_schema false) ())
