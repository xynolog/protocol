open Xynolog_protocol_schema

let v =
  Author.schema_file "weaver" "WeaverHealth"
    (Author.schema
       ~description:
         "The Weaver's health answer (WEAVER.md § Health). `status` is `ok` \
          whenever the Weaver answers: it says nothing of whether the Weaver \
          can reach the gateway or the graph."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ok" ] () );
           ( "kb",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:
                 "The DID of the knowledge base it serves: the one its \
                  settings name, which that knowledge base said it is before \
                  the Weaver connected to the graph database."
               () );
           ( "following",
             Author.schema ~ref_:(Author.ref Follower_following.v) () );
           ( "reconcile",
             Author.schema
               ~description:
                 "How far the reconcile its first sweep is followed by has got \
                  (WEAVER.md § Reconcile): the pass's `summary` when it is \
                  done, or its `error` when it failed."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "phase",
                     Author.schema ~type_:[ String ]
                       ~enum:
                         [
                           String_literal "pending";
                           String_literal "running";
                           String_literal "done";
                           String_literal "failed";
                         ]
                       () );
                   ( "summary",
                     Author.schema ~description:"What the pass found and did."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "resourcesChecked",
                             Author.schema
                               ~description:"How many resources it checked."
                               ~type_:[ Integer ] ~minimum:0.
                               ~maximum:9007199254740991. () );
                           ( "conversationsChecked",
                             Author.schema
                               ~description:"How many conversations it checked."
                               ~type_:[ Integer ] ~minimum:0.
                               ~maximum:9007199254740991. () );
                           ( "divergent",
                             Author.schema
                               ~description:
                                 "How many of either were divergent: the graph \
                                  held them otherwise than the record."
                               ~type_:[ Integer ] ~minimum:0.
                               ~maximum:9007199254740991. () );
                           ( "healed",
                             Author.schema
                               ~description:
                                 "How many of the divergent it rebuilt."
                               ~type_:[ Integer ] ~minimum:0.
                               ~maximum:9007199254740991. () );
                           ( "healFailures",
                             Author.schema
                               ~description:
                                 "How many it did not heal, because the \
                                  rebuild stopped at an event it could not \
                                  apply."
                               ~type_:[ Integer ] ~minimum:0.
                               ~maximum:9007199254740991. () );
                           ( "orphaned",
                             Author.schema
                               ~description:
                                 "How many orphaned views it found: resources \
                                  the catalog lists and the record holds no \
                                  events for. Each is counted, and not healed."
                               ~type_:[ Integer ] ~minimum:0.
                               ~maximum:9007199254740991. () );
                         ]
                       ~required:
                         [
                           "resourcesChecked";
                           "conversationsChecked";
                           "divergent";
                           "healed";
                           "healFailures";
                           "orphaned";
                         ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "error",
                     Author.schema ~description:"Why it failed."
                       ~type_:[ String ] () );
                 ]
               ~required:[ "phase" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "status"; "kb"; "following"; "reconcile" ]
       ~additional_properties:(Boolean_schema false) ())
