open Xynolog_protocol_schema

let v =
  Author.component "MarkUnarchiveCommand"
    (Author.schema
       ~description:"Bus command to unarchive a previously archived resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "storageUri",
             Author.schema
               ~description:
                 "Optional: where the resource's bytes are expected to be. \
                  When present the handler VERIFIES the file exists and fails \
                  loudly if it does not, rather than succeeding as a no-op. An \
                  instruction, not a copy of the stored fact (that lives on \
                  the primary Representation). Working-tree URI, only file:// \
                  is supported."
               ~type_:[ String ] () );
         ]
       ~required:[ "resourceId" ] ())
