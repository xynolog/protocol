open Xynolog_protocol_schema

let v =
  Author.component "MarkCommitOk"
    (Author.schema
       ~description:
         "Durability acknowledgement for a mark:commit batch: every annotation \
          named by the command is in the event log at the moment this is \
          emitted."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~description:"What the commit persisted."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "persisted",
                     Author.schema
                       ~description:
                         "Annotations the command named that are durable in \
                          the event log. Equals the batch size on success, on \
                          a first commit and on a retry alike — the commit \
                          appends only what the resource does not already hold \
                          and, of a job's batch, what nobody has removed from \
                          it since the job was first assigned, so a \
                          wholly-redundant retry has still succeeded and says \
                          so. Not an append tally: a caller must never have to \
                          read a 0 as 'all good'."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                   ( "annotationIds",
                     Author.schema
                       ~description:
                         "Ids the batch covers, whether appended now, already \
                          present, or removed since the job was first \
                          assigned."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~ref_:(Author.ref Annotation_id.v) ())
                       () );
                 ]
               ~required:[ "persisted"; "annotationIds" ]
               () );
         ]
       ~required:[ "response" ] ())
