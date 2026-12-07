open Xynolog_protocol_schema

let v =
  Author.schema_file "conformance" "ConformanceDriverLine"
    (Author.schema
       ~description:
         "A line a conformance driver writes on its standard output, one JSON \
          object each (conformance/sdk/README.md, \"The driver protocol\"; \
          conformance/worker/README.md, \"The worker driver\"): that it is \
          ready, an operation's outcome, or what its client observed as it \
          happened. The suite refuses any other line."
       ~one_of:
         [
           Author.schema ~title:"Ready"
             ~description:"The driver can take operations." ~type_:[ Object ]
             ~properties:
               [
                 ( "ready",
                   Author.schema ~description:"Written once." ~type_:[ Boolean ]
                     ~const:(Bool_literal true) () );
               ]
             ~required:[ "ready" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Ok" ~description:"The operation succeeded."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "id",
                   Author.schema ~description:"The operation's id."
                     ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                     () );
                 ( "ok",
                   Author.schema
                     ~comment:
                       "What it returned, `null` when there is nothing to \
                        return: JSON by nature."
                     () );
               ]
             ~required:[ "id"; "ok" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Failed"
             ~description:"The SDK failed the operation." ~type_:[ Object ]
             ~properties:
               [
                 ( "id",
                   Author.schema ~description:"The operation's id."
                     ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                     () );
                 ( "error",
                   Author.schema
                     ~ref_:(Author.ref Conformance_failure.v)
                     ~description:"The failure." () );
               ]
             ~required:[ "id"; "error" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Abandoned"
             ~description:
               "The suite abandoned the operation, and the SDK reported \
                nothing else."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "id",
                   Author.schema ~description:"The operation's id."
                     ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                     () );
                 ( "abandoned",
                   Author.schema ~description:"It was abandoned."
                     ~type_:[ Boolean ] ~const:(Bool_literal true) () );
               ]
             ~required:[ "id"; "abandoned" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Unsupported"
             ~description:
               "The driver has no such operation. It says so at once, before \
                it reads its next operation."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "id",
                   Author.schema ~description:"The operation's id."
                     ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                     () );
                 ( "unsupported",
                   Author.schema ~description:"It has none." ~type_:[ Boolean ]
                     ~const:(Bool_literal true) () );
               ]
             ~required:[ "id"; "unsupported" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Misuse"
             ~description:
               "The suite's arguments made no sense: the suite's mistake, \
                never the SDK's."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "id",
                   Author.schema ~description:"The operation's id."
                     ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                     () );
                 ( "misuse",
                   Author.schema ~description:"What made no sense."
                     ~type_:[ String ] () );
               ]
             ~required:[ "id"; "misuse" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"State"
             ~description:"The transport's connection state changed."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "state",
                   Author.schema
                     ~description:
                       "The state it is in now: one a case's `state` step \
                        names \
                        (definitions/schemas/conformance/conformance_step.ml), \
                        or another the case never waits for."
                     ~type_:[ String ] () );
               ]
             ~required:[ "state" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Frame"
             ~description:
               "A frame was delivered on a channel the driver listens to."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "frame",
                   Author.schema ~description:"The frame." ~type_:[ Object ]
                     ~properties:
                       [
                         ( "channel",
                           Author.schema ~description:"The channel."
                             ~type_:[ String ] () );
                         ( "payload",
                           Author.schema
                             ~comment:"The frame's payload: JSON by nature." ()
                         );
                         ( "correlationId",
                           Author.schema
                             ~description:
                               "The frame's correlation id, when it has one."
                             ~type_:[ String ] () );
                         ( "scope",
                           Author.schema ~ref_:(Author.ref Resource_id.v)
                             ~description:"The frame's scope, when it has one."
                             () );
                         ( "trace",
                           Author.schema
                             ~ref_:(Author.ref Trace_carrier.v)
                             ~description:
                               "The trace the frame was delivered in \
                                (definitions/schemas/client/types/delivered.ml \
                                `trace`), when it was delivered in one: absent \
                                when its subscriber was handed none."
                             () );
                       ]
                     ~required:[ "channel" ]
                     ~additional_properties:(Boolean_schema false) () );
               ]
             ~required:[ "frame" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"ErrorStream"
             ~description:"The error stream carried a failure."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "error",
                   Author.schema
                     ~ref_:(Author.ref Conformance_failure.v)
                     ~description:"The failure." () );
               ]
             ~required:[ "error" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Progress"
             ~description:"An upload reported how much of it has been sent."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "progress",
                   Author.schema ~description:"The report." ~type_:[ Object ]
                     ~properties:
                       [
                         ( "upload",
                           Author.schema
                             ~description:"The `upload` operation's id."
                             ~type_:[ Integer ] ~minimum:1.
                             ~maximum:9007199254740991. () );
                         ( "bytesUploaded",
                           Author.schema
                             ~description:"How many bytes it has sent."
                             ~type_:[ Integer ] ~minimum:0.
                             ~maximum:9007199254740991. () );
                         ( "totalBytes",
                           Author.schema
                             ~description:
                               "How many it will send. Absent for an upload \
                                whose source states no length."
                             ~type_:[ Integer ] ~minimum:0.
                             ~maximum:9007199254740991. () );
                       ]
                     ~required:[ "upload"; "bytesUploaded" ]
                     ~additional_properties:(Boolean_schema false) () );
               ]
             ~required:[ "progress" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Emission"
             ~description:"The live driver: an observer was given a state."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "emission",
                   Author.schema ~description:"The emission." ~type_:[ Object ]
                     ~properties:
                       [
                         ( "observer",
                           Author.schema ~description:"The observer."
                             ~type_:[ String ] () );
                         ( "state",
                           Author.schema ~description:"The state."
                             ~one_of:
                               [
                                 Author.schema ~type_:[ Object ]
                                   ~properties:
                                     [
                                       ( "status",
                                         Author.schema
                                           ~description:"Nothing to show yet."
                                           ~type_:[ String ]
                                           ~const:(String_literal "pending") ()
                                       );
                                     ]
                                   ~required:[ "status" ]
                                   ~additional_properties:(Boolean_schema false)
                                   ();
                                 Author.schema ~type_:[ Object ]
                                   ~properties:
                                     [
                                       ( "status",
                                         Author.schema
                                           ~description:"A value to show."
                                           ~type_:[ String ]
                                           ~const:(String_literal "ready") () );
                                       ( "value",
                                         Author.schema
                                           ~comment:"The value: JSON by nature."
                                           () );
                                     ]
                                   ~required:[ "status"; "value" ]
                                   ~additional_properties:(Boolean_schema false)
                                   ();
                                 Author.schema ~type_:[ Object ]
                                   ~properties:
                                     [
                                       ( "status",
                                         Author.schema
                                           ~description:"The query failed."
                                           ~type_:[ String ]
                                           ~const:(String_literal "failed") ()
                                       );
                                       ( "error",
                                         Author.schema
                                           ~ref_:
                                             (Author.ref Conformance_failure.v)
                                           ~description:"The failure." () );
                                     ]
                                   ~required:[ "status"; "error" ]
                                   ~additional_properties:(Boolean_schema false)
                                   ();
                               ]
                             () );
                       ]
                     ~required:[ "observer"; "state" ]
                     ~additional_properties:(Boolean_schema false) () );
               ]
             ~required:[ "emission" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Completed"
             ~description:
               "The live driver: the observer's live query completed."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "completed",
                   Author.schema ~description:"The observer." ~type_:[ String ]
                     () );
               ]
             ~required:[ "completed" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Claimed"
             ~description:"A worker driver: its worker claimed a job."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "claimed",
                   Author.schema
                     ~ref_:(Author.ref Conformance_held_job.v)
                     ~description:"The job the worker holds." () );
               ]
             ~required:[ "claimed" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Refused"
             ~description:"A worker driver: a claim was refused."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "refused",
                   Author.schema
                     ~ref_:(Author.ref Conformance_failure.v)
                     ~description:
                       "The refusal: with a code when the bus refused it, with \
                        none when the worker did."
                     () );
               ]
             ~required:[ "refused" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Signalled"
             ~description:
               "A worker driver: a held job's cancellation was signalled."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "signalled",
                   Author.schema ~description:"The job's id." ~type_:[ String ]
                     () );
               ]
             ~required:[ "signalled" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Stalled"
             ~description:"A worker driver: a held job stalled."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "stalled",
                   Author.schema ~description:"The job's id." ~type_:[ String ]
                     () );
               ]
             ~required:[ "stalled" ]
             ~additional_properties:(Boolean_schema false) ();
         ]
       ())
