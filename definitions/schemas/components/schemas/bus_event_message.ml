open Xynolog_protocol_schema

let v =
  Author.component "BusEventMessage"
    (Author.schema
       ~description:
         "A bus frame on the stream: `event: bus-event`, an `id:` line, and \
          one `data:` line holding the JSON-serialised BusFrame. This schema \
          describes the message with `data` already parsed."
       ~type_:[ Object ]
       ~properties:
         [
           ( "event",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "bus-event" ]
               () );
           ( "id",
             Author.schema
               ~one_of:
                 [
                   Author.schema ~ref_:(Author.ref Persisted_event_id.v) ();
                   Author.schema ~ref_:(Author.ref Reply_event_id.v) ();
                   Author.schema ~ref_:(Author.ref Ephemeral_event_id.v) ();
                 ]
               () );
           ("data", Author.schema ~ref_:(Author.ref Bus_frame.v) ());
         ]
       ~required:[ "event"; "id"; "data" ]
       ~additional_properties:(Boolean_schema false) ())
