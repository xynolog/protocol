open Xynolog_protocol_schema

let v =
  Author.table_schema "bus" "frame-cases"
    (Author.schema
       ~description:
         "definitions/tables/bus/frame_cases.ml: what a stream's reader takes \
          for a frame, and who it tells of one it refuses."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"Delivered"
                          ~description:"A frame that is delivered."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "frame",
                                Author.schema ~ref_:(Author.ref Bus_frame.v) ()
                              );
                              ( "read",
                                Author.schema
                                  ~comment:
                                    "What the channel's typed reader reads of \
                                     the payload, where that is not the \
                                     payload as the frame states it: its \
                                     channel's payload, JSON as it is given."
                                  () );
                            ]
                          ~required:[ "why"; "frame" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"FrameRefused"
                          ~description:
                            "A frame that is refused, with the correlationId \
                             its refusal carries when it carries one."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "frame",
                                Author.schema
                                  ~comment:
                                    "A frame that is refused, by BusFrame or \
                                     by its channel's typed reader: JSON, as \
                                     it is given."
                                  () );
                              ( "refused",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                              ( "member",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Fault.v "/properties/member")
                                  ~description:
                                    "The first fault's way from the frame: the \
                                     names of the members it is within, and \
                                     its own, joined by dots; empty for the \
                                     frame itself."
                                  () );
                              ( "reason",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Fault.v "/properties/reason")
                                  () );
                              ( "told",
                                Author.schema
                                  ~description:
                                    "Who is told of the refusal: the frame's \
                                     channel's readers, or the transport's \
                                     failure report."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "readers";
                                      String_literal "failure-report";
                                    ]
                                  () );
                              ( "payload",
                                Author.schema
                                  ~description:
                                    "The payload its refusal carries: the \
                                     frame's payload as the frame states it, \
                                     or none, when the frame carried none, \
                                     holds a number no double holds, or is \
                                     told to the failure report."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "as it came";
                                      String_literal "none";
                                    ]
                                  () );
                              ( "correlationId",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Bus_frame.v
                                       "/properties/correlationId")
                                  () );
                              ( "request",
                                Author.schema
                                  ~description:
                                    "What becomes of a request awaiting the \
                                     reply `c-1` on the frame's channel: it \
                                     fails with the refusal, or goes on \
                                     awaiting."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "fails";
                                      String_literal "waits";
                                    ]
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "frame";
                              "refused";
                              "member";
                              "reason";
                              "told";
                              "payload";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"LineRefused"
                          ~description:
                            "A line that is refused as it is written: one that \
                             is no JSON, a bare `NaN`, `Infinity` or word \
                             among it, or one that holds a number no double \
                             holds."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "data",
                                Author.schema
                                  ~description:
                                    "A `data` line that is no JSON, or that \
                                     holds a number no double holds, as it is \
                                     written."
                                  ~type_:[ String ] () );
                              ( "refused",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                              ( "member",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/member")
                                  () );
                              ( "reason",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/reason")
                                  () );
                              ( "told",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/told")
                                  () );
                              ( "payload",
                                Author.schema
                                  ~description:
                                    "A line refused as it is written gives its \
                                     refusal no payload: no SDK can give it as \
                                     it came."
                                  ~type_:[ String ]
                                  ~enum:[ String_literal "none" ] () );
                              ( "correlationId",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/correlationId")
                                  () );
                              ( "request",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/1/properties/request")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "data";
                              "refused";
                              "member";
                              "reason";
                              "told";
                              "payload";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
