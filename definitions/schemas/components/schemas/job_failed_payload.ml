open Xynolog_protocol_schema

let v =
  Author.component "JobFailedPayload"
    (Author.schema
       ~description:
         "Payload for the job:failed domain event — a permanent fact of the \
          resource, not operational state. It is recorded of a worker's \
          `job:fail`, and of the dispatcher's `job:conclude` when the \
          dead-worker sweep concluded the job. It carries the judgments the \
          emitter COMPUTED, not just its message: at the log they are \
          otherwise unrecoverable, the only remaining witness being a \
          flattened English string."
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "attempt",
             Author.schema
               ~description:
                 "Which attempt produced this event, 1-based (a first run is \
                  1). ALWAYS present: the queue re-runs a failed job silently, \
                  so an operator reading progress or a terminal record has no \
                  other way to tell a re-run from a first run — and provider \
                  spend, already counted in xynolog_inference_tokens_total, \
                  cannot be attributed to a repeated document without it. \
                  Stated rather than inferred from absence, because 'attempt \
                  1' is a fact the emitter always knows."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Annotation this job was attached to, when applicable"
               () );
           ("error", Author.schema ~type_:[ String ] ());
           ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
           ( "willRetry",
             Author.schema
               ~description:
                 "Whether the worker computed that the queue would re-queue \
                  this job (same predicate the queue applies, \
                  `willRetryAfter`), or, of the sweep, whether the dispatcher \
                  re-queued it. Absent means the worker stated nothing. \
                  Without it a reader of the log cannot tell a run recovering \
                  across several job:failed events from that many dead jobs."
               ~type_:[ Boolean ] () );
           ( "durability",
             Author.schema ~ref_:(Author.ref Durability_evidence.v) () );
         ]
       ~required:[ "jobId"; "jobType"; "error" ]
       ())
