open Xynolog_protocol_schema

let v =
  Author.component "ProfilesProjection"
    (Author.schema
       ~description:
         "What the principals of a knowledge base are called: the file \
          `projections/profiles.json` under the state directory, the sum of \
          the `principal:profiled` events. The Archivist writes it, and reads \
          it to name the principals a reply mentions. Written as JSON indented \
          by two spaces."
       ~type_:[ Object ]
       ~properties:
         [
           ( "profiles",
             Author.schema
               ~description:
                 "Each principal's current profile, keyed by its DID, in the \
                  order of the DIDs' bytes, whatever order their streams were \
                  read in."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~ref_:(Author.ref Profile.v) ())
               () );
         ]
       ~required:[ "profiles" ] ~additional_properties:(Boolean_schema false) ())
