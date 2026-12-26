open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerEngineConfig"
    (Author.schema
       ~description:
         "One engine a worker runs: a model, or the programs that read files \
          for their text. The two share no member: an entry that states \
          `reads` is one that reads files, and any other has a model."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Worker_model_engine_config.v) ();
           Author.schema ~ref_:(Author.ref Worker_reader_engine_config.v) ();
         ]
       ())
