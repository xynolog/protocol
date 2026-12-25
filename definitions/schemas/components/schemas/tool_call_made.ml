open Xynolog_protocol_schema

let v =
  Author.component "ToolCallMade"
    (Author.schema ~description:"A tool call of a run, with what became of it."
       ~type_:[ Object ]
       ~properties:
         [
           Tool_call.call_id;
           Tool_call.tool;
           Tool_call.arguments;
           ( "result",
             Author.schema
               ~ref_:(Author.ref Tool_call_result.v)
               ~description:
                 "What became of it. Absent until that is recorded: the call \
                  was cut off, or is under way."
               () );
         ]
       ~required:[ "callId"; "tool"; "arguments" ]
       ~additional_properties:(Boolean_schema false) ())
