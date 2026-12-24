open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobEvent"
    (Author.schema ~title:"JobEvent"
       ~description:
         "What a delegation reports as its job goes, told apart by `kind`, \
          JobEventKind's: the queue's naming of the job first, then its \
          progress, each failure the queue will try again, and each frame of \
          the job's that was refused, and last its completion. A failure the \
          queue will not try again is no event: the delegation ends with it, \
          as an error (contract/JOBS.md). Each operation that delegates \
          completes with its own verb's completion, a C, a branch of \
          JobCompleteCommand."
       ~one_of:
         [
           Author.schema ~description:"The queue took the job."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "kind",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "created" ]
                     () );
                 ( "data",
                   Author.schema
                     ~ref_:(Author.ref Job_created_result_response.v)
                     () );
               ]
             ~required:[ "kind"; "data" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~description:"The job's progress." ~type_:[ Object ]
             ~properties:
               [
                 ( "kind",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "progress" ]
                     () );
                 ("data", Author.schema ~ref_:(Author.ref Job_progress.v) ());
               ]
             ~required:[ "kind"; "data" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema
             ~description:
               "The job failed, and the queue will try it again: its job:fail, \
                or the dispatcher's job:conclude of the sweep, which is one, \
                says `willRetry`. Any other failure ends the delegation \
                instead, as job.failed (contract/JOBS.md)."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "kind",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "failed" ]
                     () );
                 ("data", Author.schema ~ref_:(Author.ref Job_fail_command.v) ());
               ]
             ~required:[ "kind"; "data" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema
             ~description:
               "A frame of the job's was refused: its channel, the member at \
                fault, and why."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "kind",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "refused" ]
                     () );
                 ( "data",
                   Author.schema ~type_:[ Object ]
                     ~properties:
                       [
                         ( "channel",
                           Author.schema
                             ~ref_:
                               (Author.ref_at Frame_refusal.v
                                  "/properties/channel")
                             ~description:"The channel the frame came on." () );
                         ( "member",
                           Author.schema
                             ~ref_:
                               (Author.ref_at Frame_refusal.v
                                  "/properties/member")
                             ~description:
                               "The member at fault, named by its way from the \
                                frame."
                             () );
                         ( "reason",
                           Author.schema
                             ~ref_:
                               (Author.ref_at Frame_refusal.v
                                  "/properties/reason")
                             () );
                       ]
                     ~required:[ "channel"; "member"; "reason" ]
                     ~additional_properties:(Boolean_schema false) () );
               ]
             ~required:[ "kind"; "data" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~description:"The job completed." ~type_:[ Object ]
             ~properties:
               [
                 ( "kind",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "complete" ]
                     () );
                 ( "data",
                   Author.schema
                     ~ref_:(Author.ref Job_complete_command.v)
                     ~description:
                       "The completion, a C: the delegating verb's own branch \
                        of JobCompleteCommand."
                     ~type_parameter:"C" () );
               ]
             ~required:[ "kind"; "data" ]
             ~additional_properties:(Boolean_schema false) ();
         ]
       ~discriminator:(Author.discriminator "kind")
       ~type_parameters:[ "C" ] ())
