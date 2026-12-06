open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceSignalResult"
    (Author.schema ~title:"ServiceSignalResult"
       ~description:
         "A signal sent, or not needed. The instance's exit is its run's \
          answer, not this one."
       ~type_:[ Object ]
       ~properties:
         [
           ( "delivered",
             Author.schema
               ~description:
                 "Whether the instance still ran when the signal came. false: \
                  it has exited, and its run's answer is on its way; nothing \
                  was sent."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "delivered" ] ~additional_properties:(Boolean_schema false)
       ())
