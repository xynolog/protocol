open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "WorkerKnowledgeBase"
    (Author.schema ~title:"WorkerKnowledgeBase"
       ~description:
         "What one worker of this machine is to one knowledge base: whether it \
          is switched on there, and the models it does the jobs with."
       ~type_:[ Object ]
       ~properties:
         [
           ("did", Author.schema ~ref_:(Author.ref Kb_did.v) ());
           ( "root",
             Author.schema
               ~description:
                 "Its clone on this machine. Absent for a knowledge base \
                  somebody else runs, which xynolog worker kb add put on the \
                  worker's list."
               ~type_:[ String ] () );
           ( "on",
             Author.schema
               ~description:
                 "Whether the worker is switched on there. Where it is not, \
                  its account there is locked, so it signs in to nothing and \
                  reads nothing; at an issuer somebody else runs, that is \
                  theirs to do. For a knowledge base that has never started, \
                  it is what its first start will do: local, and each worker \
                  this machine provides whose every provider the knowledge \
                  base's own document names, are on."
               ~type_:[ Boolean ] () );
           ( "jobs",
             Author.schema ~ref_:(Author.ref Job_engines.v)
               ~description:
                 "The model it does each job with there, of the jobs a model \
                  does. It claims none of those that is absent here."
               () );
         ]
       ~required:[ "did"; "on"; "jobs" ]
       ~additional_properties:(Boolean_schema false) ())
