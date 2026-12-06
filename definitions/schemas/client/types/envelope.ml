open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "Envelope"
    (Author.schema ~title:"Envelope"
       ~description:
         "What a frame carries beside its channel and its payload, as an \
          emitter gives it: BusFrame's correlation id, and the scope it is \
          published on, each absent when the frame carries none."
       ~type_:[ Object ]
       ~properties:
         [
           ( "correlationId",
             Author.schema
               ~ref_:(Author.ref_at Bus_frame.v "/properties/correlationId")
               () );
           ( "scope",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource scope to publish the frame on; absent to \
                  publish on none."
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
