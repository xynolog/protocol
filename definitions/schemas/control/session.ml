open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Session"
    (Author.schema ~title:"Session"
       ~description:
         "The launcher's own stored sign-in for a stack (xynolog login), never \
          Desktop's. No token is in it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "state",
             Author.schema
               ~description:
                 "valid: the stack's gateway accepts the stored token. \
                  expired: it refuses it (a refresh, or xynolog login, renews \
                  it). unverified: the stack did not answer. none: nothing is \
                  stored."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "valid";
                   String_literal "expired";
                   String_literal "unverified";
                   String_literal "none";
                 ]
               () );
           ( "email",
             Author.schema
               ~description:
                 "The email the session was signed in as, when the store \
                  records one."
               ~type_:[ String ] () );
         ]
       ~required:[ "state" ] ~additional_properties:(Boolean_schema false) ())
