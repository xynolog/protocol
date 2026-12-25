open Xynolog_protocol_schema

(* A log's name, where one is a property's. *)
let named = Author.schema ~ref_:(Author.ref Archivist_stream_name.v) ()

let v =
  Author.table_schema "follower" "follow-cases"
    (Author.schema
       ~description:
         "definitions/tables/follower/follow_cases.ml: how a follower of the \
          record takes each log it follows."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "record",
                          Author.schema
                            ~description:
                              "Each log of the record, by its name, and the \
                               type of each of its events, in order: the first \
                               is its event 1."
                            ~type_:[ Object ] ~property_names:named
                            ~additional_properties:
                              (Author.schema ~type_:[ Array ]
                                 ~items:
                                   (Author.schema
                                      ~description:"An event's type."
                                      ~type_:[ String ] ~pattern:"^\\S+$" ())
                                 ())
                            () );
                        ( "fold",
                          Author.schema
                            ~description:
                              "What the projector does with an event."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "uses",
                                  Author.schema
                                    ~description:
                                      "The types the projector applies."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/cases/items/properties/record/additionalProperties/items")
                                         ())
                                    () );
                                ( "refuses",
                                  Author.schema
                                    ~description:
                                      "The events the projector refuses as \
                                       recorded."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~description:"An event of the record."
                                         ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "log",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref
                                                      Archivist_stream_name.v)
                                                 () );
                                             ( "sequence",
                                               Author.schema
                                                 ~description:
                                                   "The event's place in its \
                                                    log, from 1."
                                                 ~type_:[ Integer ] ~minimum:1.
                                                 ~maximum:9007199254740991. ()
                                             );
                                           ]
                                         ~required:[ "log"; "sequence" ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                                ( "fails",
                                  Author.schema
                                    ~description:
                                      "The events whose taking fails for a \
                                       passing reason."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "log",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref
                                                      Archivist_stream_name.v)
                                                 () );
                                             ( "sequence",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/fold/properties/refuses/items/properties/sequence")
                                                 () );
                                             ( "times",
                                               Author.schema
                                                 ~description:
                                                   "How many takings of it \
                                                    fail before one succeeds."
                                                 ~type_:[ Integer ] ~minimum:1.
                                                 ~maximum:9007199254740991. ()
                                             );
                                           ]
                                         ~required:
                                           [ "log"; "sequence"; "times" ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                              ]
                            ~required:[ "uses"; "refuses"; "fails" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "follows",
                          Author.schema
                            ~description:
                              "The logs followed, by what they are of: every \
                               log of each kind named."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~ref_:Bus_registry.stream_kind ())
                            ~unique_items:true () );
                        ( "cursors",
                          Author.schema
                            ~description:"Each log's cursor at the start."
                            ~type_:[ Object ] ~property_names:named
                            ~additional_properties:
                              (Author.schema
                                 ~description:
                                   "The sequence of the last event taken of \
                                    the log."
                                 ~type_:[ Integer ] ~minimum:1.
                                 ~maximum:9007199254740991. ())
                            () );
                        ( "withNoCursor",
                          Author.schema
                            ~description:
                              "How the projector starts a log that has no \
                               cursor at the start."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "from-the-first";
                                String_literal "own-start";
                              ]
                            () );
                        ( "steps",
                          Author.schema
                            ~description:
                              "What is done, in order, each let settle before \
                               the next."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema ~title:"Start"
                                       ~description:
                                         "The follower starts, and sweeps."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "start",
                                             Author.schema ~type_:[ Boolean ]
                                               ~enum:[ Bool_literal true ] () );
                                         ]
                                       ~required:[ "start" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Record"
                                       ~description:
                                         "An event is added to the record, and \
                                          not delivered."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "record",
                                             Author.schema
                                               ~description:"The event added."
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "log",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Archivist_stream_name
                                                            .v)
                                                       () );
                                                   ( "type",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/cases/items/properties/record/additionalProperties/items")
                                                       () );
                                                 ]
                                               ~required:[ "log"; "type" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) () );
                                         ]
                                       ~required:[ "record" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Deliver"
                                       ~description:
                                         "The record's event is delivered, \
                                          live."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "deliver",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/fold/properties/refuses/items")
                                               () );
                                         ]
                                       ~required:[ "deliver" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Drop"
                                       ~description:"The stream drops."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "drop",
                                             Author.schema ~type_:[ Boolean ]
                                               ~enum:[ Bool_literal true ] () );
                                         ]
                                       ~required:[ "drop" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Reopen"
                                       ~description:"The stream opens again."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "reopen",
                                             Author.schema ~type_:[ Boolean ]
                                               ~enum:[ Bool_literal true ] () );
                                         ]
                                       ~required:[ "reopen" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            () );
                        ( "taken",
                          Author.schema
                            ~description:
                              "For each log something was taken of, every \
                               event taken, in order."
                            ~type_:[ Object ] ~property_names:named
                            ~additional_properties:
                              (Author.schema ~type_:[ Array ]
                                 ~items:
                                   (Author.schema ~type_:[ Object ]
                                      ~properties:
                                        [
                                          ( "sequence",
                                            Author.schema
                                              ~ref_:
                                                (Author.local
                                                   "/properties/cases/items/properties/fold/properties/refuses/items/properties/sequence")
                                              () );
                                          ( "how",
                                            Author.schema ~type_:[ String ]
                                              ~enum:
                                                [
                                                  String_literal "applied";
                                                  String_literal "nothing";
                                                  String_literal "refused";
                                                ]
                                              () );
                                        ]
                                      ~required:[ "sequence"; "how" ]
                                      ~additional_properties:
                                        (Boolean_schema false) ())
                                 ())
                            () );
                        ( "cursorsAfter",
                          Author.schema
                            ~description:"Each log's cursor at the end."
                            ~type_:[ Object ] ~property_names:named
                            ~additional_properties:
                              (Author.schema
                                 ~ref_:
                                   (Author.local
                                      "/properties/cases/items/properties/cursors/additionalProperties")
                                 ())
                            () );
                        ( "stopped",
                          Author.schema
                            ~description:"The logs a failed taking has stopped."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Archivist_stream_name.v)
                                 ())
                            () );
                        ( "startedOwnWay",
                          Author.schema
                            ~description:
                              "The logs started the projector's own way."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Archivist_stream_name.v)
                                 ())
                            () );
                      ]
                    ~required:
                      [
                        "why";
                        "record";
                        "fold";
                        "follows";
                        "cursors";
                        "withNoCursor";
                        "steps";
                        "taken";
                        "cursorsAfter";
                        "stopped";
                        "startedOwnWay";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
