open Xynolog_protocol_schema

let v =
  Author.component "JobWorkersRecord"
    (Author.schema
       ~description:
         "What an account said last of its workers, as the queue stores it: \
          with the client that said it and its number, by which a copy that \
          comes late is told. Where the queue keeps these records is the job \
          storage layout, definitions/tables/jobs/storage.ml."
       ~type_:[ Object ]
       ~properties:
         [
           ("said", Author.schema ~ref_:(Author.ref Job_workers_of_account.v) ());
           ("client", Job_register_workers_command.client);
           ("number", Job_register_workers_command.number);
         ]
       ~required:[ "said"; "client"; "number" ]
       ~additional_properties:(Boolean_schema false) ())
