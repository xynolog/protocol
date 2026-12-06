open Xynolog_protocol_schema

let v =
  Author.schema_file "dispatcher" "DispatcherHealth"
    (Author.schema
       ~description:
         "The dispatcher's liveness answer. It answers only once its queue has \
          connected and its bus pumps are attached, so a 200 means it can take \
          work."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "queue",
             Author.schema ~description:"The queue it holds." ~type_:[ String ]
               ~enum:[ String_literal "jetstream" ]
               () );
         ]
       ~required:[ "status"; "queue" ]
       ~additional_properties:(Boolean_schema false) ())
