open Xynolog_protocol_schema

let json comment = Author.schema ~comment ()

let text description =
  Author.schema ~description ~type_:[ String ] ~min_length:1 ()

(* A principal, by its DID. *)
let did description = Author.schema ~ref_:(Author.ref User_id.v) ~description ()

let object_ ?title ?description ~required properties =
  Author.schema ?title ?description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let events ?min_items description =
  Author.schema ~description ~type_:[ Array ]
    ~items:
      (json
         "The StoredEventResponse it is \
          (definitions/schemas/components/schemas/stored_event_response.ml).")
    ?min_items ()

let instrument =
  json
    "What it was done with, a list of Instrument \
     (definitions/schemas/components/schemas/instrument.ml). Absent where \
     nobody said."

let v =
  Author.table_schema "archivist" "ask-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/ask_cases.ml: what somebody asks of a \
          conversation, and what is recorded of it or why it is refused."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "resources",
             events ~min_items:1
               "The events of the resources that are there in every case, each \
                resource's from its first." );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (object_
                    ~required:[ "why"; "events"; "asked"; "comesTo" ]
                    [
                      ( "why",
                        Author.schema
                          ~ref_:
                            (Author.ref_at Case_table.v
                               "/properties/cases/items/properties/why")
                          () );
                      ( "events",
                        events
                          "Every event of the conversation that is asked \
                           about, from its first. None, where it has not \
                           begun." );
                      ( "asked",
                        object_ ~description:"What is asked, and by whom."
                          ~required:[ "operation"; "userId"; "payload" ]
                          [
                            ( "operation",
                              text
                                "The command, by its channel in \
                                 definitions/tables/bus/registry.ml." );
                            ("userId", did "Whoever asks.");
                            ( "payload",
                              json
                                "The command as it is sent, without the \
                                 `_userId` that the gateway sets." );
                          ] );
                      ( "comesTo",
                        Author.schema
                          ~one_of:
                            [
                              object_ ~title:"Recorded"
                                ~description:
                                  "What is recorded. Nothing, where it is \
                                   recorded already."
                                ~required:[ "recorded" ]
                                [
                                  ( "recorded",
                                    Author.schema
                                      ~description:
                                        "Each event, in order, but for what \
                                         the record gives it: its `id`, its \
                                         `timestamp`, its `version` and its \
                                         `metadata`."
                                      ~type_:[ Array ]
                                      ~items:
                                        (object_
                                           ~required:
                                             [ "type"; "userId"; "payload" ]
                                           [
                                             ("type", text "The event's type.");
                                             ( "userId",
                                               did "Whoever it is recorded of."
                                             );
                                             ("instrument", instrument);
                                             ( "payload",
                                               json
                                                 "The payload its type has \
                                                  (definitions/tables/bus/registry.ml)."
                                             );
                                           ])
                                      () );
                                ];
                              object_ ~title:"Refused"
                                ~description:
                                  "Which refusal it is. Nothing is recorded."
                                ~required:[ "refusal"; "filled" ]
                                [
                                  ( "refusal",
                                    text
                                      "Its name in \
                                       definitions/tables/archivist/messages.ml's \
                                       `refusals`." );
                                  ( "filled",
                                    Author.schema
                                      ~description:
                                        "What fills each `{name}` of its \
                                         message, by that name."
                                      ~type_:[ Object ]
                                      ~additional_properties:
                                        (Author.schema ~type_:[ String ] ())
                                      () );
                                ];
                            ]
                          () );
                    ])
               () );
         ]
       ~required:[ "resources"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
