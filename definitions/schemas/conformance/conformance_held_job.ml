open Xynolog_protocol_schema

let record_members, record_required =
  match snd (Author.lower Held_job_record.v) with
  | Schema { properties = Some members; required = Some required; _ } ->
      (members, required)
  | Schema _ | Boolean_schema _ ->
      invalid_arg "HeldJobRecord states no properties or no required"

let v =
  Author.schema_file "conformance" "ConformanceHeldJob"
    (Author.schema
       ~description:
         "A job a worker driver's worker holds, as its claimed line reports it \
          (conformance/worker/README.md, \"The worker driver\"): every member \
          of its HeldJobRecord, as the worker read the record, and the held \
          job's `description`."
       ~type_:[ Object ]
       ~properties:
         (record_members
         @ [
             ( "description",
               Author.schema
                 ~description:
                   "The params the worker hands out, as its verb's: a `mark` \
                    job's MarkJobParams, a `yield` job's GenerationJobParams, \
                    without what the dispatcher adds \
                    (contract/WORKER-CONTRACT.md R3)."
                 ~one_of:
                   [
                     Author.schema ~ref_:(Author.ref Mark_job_params.v) ();
                     Author.schema ~ref_:(Author.ref Generation_job_params.v) ();
                   ]
                 () );
           ])
       ~required:(record_required @ [ "description" ])
       ~additional_properties:(Boolean_schema false) ())
