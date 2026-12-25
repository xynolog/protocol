open Xynolog_protocol_schema

let v =
  Author.component "StoredEventResponse"
    (Author.schema
       ~description:
         "A persisted domain event with metadata. Flat shape — event fields \
          and metadata are peers."
       ~type_:[ Object ]
       ~properties:
         [
           ( "id",
             Author.schema ~description:"Unique event ID (UUID)"
               ~type_:[ String ] () );
           ( "type",
             Author.schema
               ~description:"Event type (flow verb name, e.g. mark:added)"
               ~type_:[ String ] () );
           ( "timestamp",
             Author.schema ~description:"When the event occurred"
               ~type_:[ String ] ~format:Date_time () );
           ( "userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:"DID of the user who triggered the event" () );
           Instrument.member
             "What the emitter did this with, each thing by its name, as the \
              command or upload that appended this event states it: their own \
              word, which nothing checks. Who they are, `userId`, is verified. \
              Absent when they stated nothing, and on an event no emitter's \
              command appended.";
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource whose stream the event is in. Absent from an \
                  event of any other stream."
               () );
           ( "version",
             Author.schema ~description:"Event schema version"
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "payload",
             Author.schema ~description:"Event-type-specific payload"
               ~type_:[ Object ] ~additional_properties:(Boolean_schema true) ()
           );
           ("metadata", Author.schema ~ref_:(Author.ref Event_metadata.v) ());
         ]
       ~required:
         [
           "id"; "type"; "timestamp"; "userId"; "version"; "payload"; "metadata";
         ]
       ())
