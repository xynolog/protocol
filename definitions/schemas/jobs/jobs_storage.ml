open Xynolog_protocol_schema

let bucket description =
  Author.schema ~description ~type_:[ Object ]
    ~properties:
      [
        ("name", Author.schema ~type_:[ String ] ~min_length:1 ());
        ( "record",
          Author.schema
            ~description:"The component schema each of the bucket's values is."
            ~type_:[ String ] ~min_length:1 () );
      ]
    ~required:[ "name"; "record" ] ~additional_properties:(Boolean_schema false)
    ()

let v =
  Author.table_schema "jobs" "storage"
    (Author.schema
       ~description:
         "definitions/tables/jobs/storage.ml: where the job queue keeps its \
          state on the broker."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "stream",
             Author.schema
               ~description:"The work-queue stream every job is published into."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("name", Author.schema ~type_:[ String ] ~min_length:1 ());
                   ( "subjectRoot",
                     Author.schema
                       ~description:
                         "The root of the subjects the stream captures: a job \
                          is published on `<subjectRoot>.<jobType>`."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "name"; "subjectRoot" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "consumer",
             Author.schema
               ~description:
                 "The durable consumer that delivers each job to the \
                  dispatcher holding its lease."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "durableName",
                     Author.schema ~type_:[ String ] ~min_length:1 () );
                   ( "maxAckPending",
                     Author.schema
                       ~description:
                         "How many messages the broker delivers before one of \
                          them is acknowledged. `-1` is any number."
                       ~type_:[ Integer ] ~minimum:(-1.)
                       ~maximum:9007199254740991. () );
                 ]
               ~required:[ "durableName"; "maxAckPending" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "bucket",
             bucket
               "The KV bucket that keeps one record per job, keyed by the \
                job's id." );
           ( "workers",
             bucket
               "The KV bucket that keeps what each account said last of its \
                workers, keyed by the SHA-256 of the account's DID." );
         ]
       ~required:[ "$comment"; "stream"; "consumer"; "bucket"; "workers" ]
       ~additional_properties:(Boolean_schema false) ())
