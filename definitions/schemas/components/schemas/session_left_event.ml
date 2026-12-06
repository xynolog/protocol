open Xynolog_protocol_schema

let v =
  Author.component "SessionLeftEvent"
    (Author.schema
       ~description:
         "A participant's live connection to this KB ended — the SSE stream \
          aborted. Carries the same connectionId as the session:joined that \
          opened it, so a consumer tracking who is present can retire the \
          right connection rather than assuming one per participant."
       ~type_:[ Object ]
       ~properties:
         [
           ( "participant",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "DID of the authenticated principal on that connection."
               () );
           ( "connectionId",
             Author.schema
               ~description:
                 "The connectionId announced by the matching session:joined."
               ~type_:[ String ] () );
         ]
       ~required:[ "participant"; "connectionId" ]
       ())
