open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Progress"
    (Author.schema ~title:"Progress"
       ~description:
         "One line of what an operation is doing, as the command line would \
          tell a person, without colour. A secret value the launcher generated \
          or read never appears in one."
       ~type_:[ Object ]
       ~properties:
         [
           ("requestId", Author.schema ~ref_:(Author.ref Request_id.v) ());
           ( "kind",
             Author.schema
               ~description:
                 "What the line is: narration (log, note), an outcome (ok, \
                  warn, fail), a heading (banner, section), a timestamp \
                  (stamp), a runtime command about to run (command), or text \
                  the operation printed (output)."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "log";
                   String_literal "note";
                   String_literal "ok";
                   String_literal "warn";
                   String_literal "fail";
                   String_literal "banner";
                   String_literal "section";
                   String_literal "stamp";
                   String_literal "command";
                   String_literal "output";
                 ]
               () );
           ("text", Author.schema ~description:"The line." ~type_:[ String ] ());
         ]
       ~required:[ "requestId"; "kind"; "text" ]
       ~additional_properties:(Boolean_schema false) ())
