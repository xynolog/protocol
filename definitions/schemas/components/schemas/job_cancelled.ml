open Xynolog_protocol_schema

let v =
  Author.component "JobCancelled"
    (Author.schema ~description:"A job cancelled before it concluded."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "cancelled" ]
               () );
           ("metadata", Author.schema ~ref_:(Author.ref Job_metadata.v) ());
           ("params", Author.schema ~ref_:(Author.ref Job_params.v) ());
           ( "startedAt",
             Author.schema
               ~description:
                 "When its claim was made; absent when it was cancelled while \
                  pending."
               ~type_:[ String ] () );
           ( "completedAt",
             Author.schema ~description:"When it was cancelled."
               ~type_:[ String ] () );
           ( "cancelledBy",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The DID of the principal who asked for the cancellation: \
                  whoever sent the `job:cancel-requested` that cancelled it \
                  pending, or whose request its running record held. Absent \
                  when the queue has no record of who asked: the worker that \
                  stopped it is not named in their place."
               () );
         ]
       ~required:[ "status"; "metadata"; "params"; "completedAt" ]
       ~additional_properties:(Boolean_schema false) ())
