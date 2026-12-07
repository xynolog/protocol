open Xynolog_protocol_schema

let v =
  Author.table_schema "principals" "roles"
    (Author.schema
       ~description:
         "definitions/tables/principals/roles.ml: the claims a token carries \
          for the gateway to read its holder's roles and kind by, and each \
          role."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "rolesClaim",
             Author.schema
               ~description:
                 "The claim whose value is a flat array of the account's roles."
               ~type_:[ String ] ~min_length:1 () );
           ( "roles",
             Author.schema ~description:"Each role the gateway reads."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "role",
                          Author.schema
                            ~description:"The role, as the token carries it."
                            ~type_:[ String ] ~pattern:"^[a-z]+(-[a-z]+)*$" ()
                        );
                        ( "docs",
                          Author.schema ~description:"What it grants, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "role"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "kindClaim",
             Author.schema
               ~description:
                 "The claim that says what kind of account the token's is."
               ~type_:[ String ] ~min_length:1 () );
           ( "agentKind",
             Author.schema
               ~description:
                 "What the kind claim holds on an agent's account. A person's \
                  account carries any other value, or none."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "$comment"; "rolesClaim"; "roles"; "kindClaim"; "agentKind" ]
       ~additional_properties:(Boolean_schema false) ())
