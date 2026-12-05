open Schema

let v =
  Author.schema_file "dispatcher" "DispatcherHealth"
    (Author.schema ~type_:[ Object ]
       ~description:
         "The dispatcher's liveness answer. It answers only once its queue has \
          connected and its bus pumps are attached, so a 200 means it can take \
          work."
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "queue",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "jetstream" ]
               ~description:"The queue it holds." () );
         ]
       ~required:[ "status"; "queue" ]
       ~additional_properties:(Boolean_schema false) ())
