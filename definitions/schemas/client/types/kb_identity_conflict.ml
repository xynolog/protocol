open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "KbIdentityConflict"
    (Author.schema ~title:"KbIdentityConflict"
       ~description:
         "A different knowledge base answers at a registered address. Both \
          dids, because neither alone says what to do: a person has to \
          recognise which knowledge base they registered and which one \
          answers. What the session's signals raise \
          (definitions/tables/client/surface.ml's `sessionSignals`)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "expectedDid",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:"The did the entry records." () );
           ( "observedDid",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:"The did the knowledge base that answered reported."
               () );
         ]
       ~required:[ "expectedDid"; "observedDid" ]
       ~additional_properties:(Boolean_schema false) ())
