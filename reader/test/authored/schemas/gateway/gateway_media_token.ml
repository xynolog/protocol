open Schema

(* A closed object of members that are each one string, and all required. *)
let fixed ~description members =
  Author.schema ~type_:[ Object ] ~description
    ~properties:
      (List.map
         (fun (name, value) ->
           ( name,
             Author.schema ~type_:[ String ] ~enum:[ String_literal value ] ()
           ))
         members)
    ~required:(List.map fst members)
    ~additional_properties:(Boolean_schema false) ()

let v =
  Author.table_schema "gateway" "media-token"
    (Author.schema
       ~description:"gateway/media-token.json: what a media token is."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "header",
             fixed ~description:"Its JOSE header, exactly."
               [ ("alg", "HS256"); ("typ", "JWT") ] );
           ( "claims",
             fixed
               ~description:
                 "Its claims beside `iat` and `exp`, each filled as the table \
                  says."
               [
                 ("purpose", "media");
                 ("iss", "{domain}");
                 ("sub", "{resourceId}");
               ] );
           ( "lifetimeSeconds",
             Author.schema ~type_:[ Integer ] ~minimum:1.
               ~maximum:9007199254740991. ~description:"`exp` less `iat`." () );
         ]
       ~required:[ "$comment"; "header"; "claims"; "lifetimeSeconds" ]
       ~additional_properties:(Boolean_schema false) ())
