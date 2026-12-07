open Xynolog_protocol_schema

let v =
  Author.table_schema "sign-in-store" "owner-only"
    (Author.schema
       ~description:
         "definitions/tables/sign_in_store/owner_only.ml: how a writer keeps a \
          directory and a file to its owner."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "directoryMode",
             Author.schema ~description:"A mode, on a system that has modes."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "value",
                     Author.schema ~description:"The mode, in octal."
                       ~type_:[ String ] ~pattern:"^0[0-7]{3}$" () );
                   ("docs", Author.schema ~type_:[ String ] ~pattern:"\\S" ());
                 ]
               ~required:[ "value"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "fileMode",
             Author.schema ~ref_:(Author.local "/properties/directoryMode") ()
           );
           ( "directoryAccessList",
             Author.schema ~description:"An access list, on Windows."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "value",
                     Author.schema
                       ~description:
                         "The access list in SDDL, with `{owner}` where the \
                          owner's SID goes."
                       ~type_:[ String ] ~pattern:"^D:\\S+$" () );
                   ("docs", Author.schema ~type_:[ String ] ~pattern:"\\S" ());
                 ]
               ~required:[ "value"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "fileAccessList",
             Author.schema
               ~ref_:(Author.local "/properties/directoryAccessList")
               () );
         ]
       ~required:
         [
           "$comment";
           "directoryMode";
           "fileMode";
           "directoryAccessList";
           "fileAccessList";
         ]
       ~additional_properties:(Boolean_schema false) ())
