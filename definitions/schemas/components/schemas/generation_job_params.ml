open Xynolog_protocol_schema

let v =
  Author.component "GenerationJobParams"
    (Author.schema
       ~description:
         "The parameters of a `yield` job that yields a resource: what it is \
          asked to make (GenerationJobRequest) and the gathered context it is \
          made from. The job's resource is derived from `context.focus` by the \
          dispatcher (resource focus → focus.resource; annotation focus → \
          focus.sourceResource, with the worker binding to focus.annotation), \
          and the dispatcher refuses a parameter this schema does not name."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Generation_job_request.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "context",
                   Author.schema
                     ~ref_:(Author.ref Gathered_context.v)
                     ~description:
                       "The gathered context that grounds the generation. Its \
                        `focus` names the anchor: the DISPATCHER derives the \
                        job's resourceId from it (resource focus → \
                        focus.resource; annotation focus → \
                        focus.sourceResource, with the worker auto-binding to \
                        focus.annotation) and REJECTS a caller-supplied id — \
                        the context is authoritative. Under `cite`, the ids \
                        its embedding carries are the only valid citation \
                        targets."
                     () );
               ]
             ~required:[ "context" ] ();
         ]
       ())
