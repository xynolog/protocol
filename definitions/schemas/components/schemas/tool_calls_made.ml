open Xynolog_protocol_schema

let v =
  Author.component "ToolCallsMade"
    (Author.schema
       ~description:
         "The tools a model called at once in a run, and what it said beside \
          them."
       ~type_:[ Object ]
       ~properties:
         [
           Tools_called_payload.said;
           ( "calls",
             Author.schema
               ~description:"Each call, in the order the model made them."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Tool_call_made.v) ())
               ~min_items:1 () );
           ( "by",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:"Who recorded the calls: the event's `userId`." ()
           );
           Instrument.member
             "What the calls were made with, by their own account. Absent when \
              they said nothing.";
           ( "called",
             Author.schema
               ~description:"When the calls were recorded, before any was run."
               ~type_:[ String ] ~format:Date_time () );
         ]
       ~required:[ "calls"; "by"; "called" ]
       ~additional_properties:(Boolean_schema false) ())
