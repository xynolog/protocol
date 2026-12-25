open Xynolog_protocol_schema

let v =
  Author.component "ToolCallResult"
    (Author.schema
       ~description:
         "What became of a tool call, and what the model was told, as the \
          conversation's log recorded it."
       ~type_:[ Object ]
       ~properties:
         [
           Tool_returned_payload.outcome;
           Tool_returned_payload.told;
           ( "by",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:"Who recorded it: the event's `userId`." () );
           Instrument.member
             "What they recorded it with, by their own account: the \
              application, or the program that ran the tool. Absent when they \
              said nothing.";
           ( "returned",
             Author.schema ~description:"When it was recorded."
               ~type_:[ String ] ~format:Date_time () );
         ]
       ~required:[ "outcome"; "told"; "by"; "returned" ]
       ~additional_properties:(Boolean_schema false) ())
