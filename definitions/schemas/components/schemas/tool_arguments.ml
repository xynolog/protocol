open Xynolog_protocol_schema

let v =
  Author.component "ToolArguments"
    (Author.schema
       ~description:
         "A tool call's arguments, by name, as the model gave them, in no \
          model API's shape. A member under a name a credential goes by is \
          refused, however deep in them it is; a credential under any other \
          name is recorded as any argument is."
       ~type_:[ Object ] ~property_names:Tool_argument.member_name
       ~additional_properties:
         (Author.schema ~ref_:(Author.ref Tool_argument.v) ())
       ())
