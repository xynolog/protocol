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
         "A job as the dispatcher holds it. Its `status` decides which \
          timestamps and outcome fields it carries. It is what the queue \
          stores, inside a JobRecord, what a claim returns (`job:claimed`, \
          always `running`), and what a status and a list answer and an \
          announcement tells (`job:status-result`, `job:list-result`, \
          `job:announce`), a `yield` job's params there without their \
          `context`."
       ~one_of:
         (List.map
            (fun (_, job) -> Author.schema ~ref_:(Author.ref job) ())
            states)
       ~discriminator:(Author.discriminator ~mapping:states "status")
       ())
