open Xynolog_protocol_schema

let v =
  Author.component "BrowseProfilesResult"
    (Author.schema
       ~description:
         "The profiles of the principals asked after: each that has one, keyed \
          by DID. A DID with no profile is absent, and is named by no one."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "profiles",
                     Author.schema ~description:"Each profile, keyed by DID."
                       ~type_:[ Object ]
                       ~additional_properties:
                         (Author.schema ~ref_:(Author.ref Profile.v) ())
                       () );
                 ]
               ~required:[ "profiles" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "response" ] ())
