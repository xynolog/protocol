open Xynolog_protocol_schema

(* Every state a job has, and the schema of a job in it. *)
let states =
  [
    ("pending", Job_pending.v);
    ("running", Job_running.v);
    ("complete", Job_complete.v);
    ("failed", Job_failed.v);
    ("cancelled", Job_cancelled.v);
  ]

(* A job's state, where a case says it and no more of the job. *)
let status =
  Author.schema ~type_:[ String ]
    ~enum:(List.map (fun (state, _) -> Schema.String_literal state) states)
    ()

let v =
  Author.component "Job"
    (Author.schema
       ~description:
         "A job as the dispatcher holds it, and as everybody is given it: \
          stored, answered, listed and announced alike, so that one \
          `metadata.revision` is one job. Its `status` decides what else it \
          says. What a job that yields a resource is to make it from, its \
          `context`, is never in it: it stands beside the job where the queue \
          stores it, in a JobRecord, and where whoever holds it is given it \
          (`job:take-ok`, `job:claimed`)."
       ~one_of:
         (List.map
            (fun (_, job) -> Author.schema ~ref_:(Author.ref job) ())
            states)
       ~discriminator:(Author.discriminator ~mapping:states "status")
       ())
