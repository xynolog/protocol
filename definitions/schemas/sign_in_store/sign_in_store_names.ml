open Xynolog_protocol_schema

let v =
  Author.table_schema "sign-in-store" "names"
    (Author.schema
       ~description:
         "definitions/tables/sign_in_store/names.ml: the names of the store's \
          files in the state home, and where on its lock a Windows writer \
          locks."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "document",
             Author.schema ~description:"The store's name in the state home."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "value",
                     Author.schema
                       ~description:
                         "The name: lowercase letters and hyphens, then \
                          `.json`."
                       ~type_:[ String ] ~pattern:"^[a-z][a-z-]*\\.json$" () );
                   ("docs", Author.schema ~type_:[ String ] ~pattern:"\\S" ());
                 ]
               ~required:[ "value"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "lock",
             Author.schema ~description:"The lock's name in the state home."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "value",
                     Author.schema
                       ~description:
                         "The name: lowercase letters and hyphens, then \
                          `.lock`."
                       ~type_:[ String ] ~pattern:"^[a-z][a-z-]*\\.lock$" () );
                   ("docs", Author.schema ~type_:[ String ] ~pattern:"\\S" ());
                 ]
               ~required:[ "value"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "windowsLockOffsetHigh",
             Author.schema
               ~description:
                 "The high 32 bits of the offset of the first byte a Windows \
                  writer locks (LockFileEx's OffsetHigh)."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "value",
                     Author.schema ~type_:[ Integer ] ~minimum:1.
                       ~maximum:4294967295. () );
                   ("docs", Author.schema ~type_:[ String ] ~pattern:"\\S" ());
                 ]
               ~required:[ "value"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "windowsLockLength",
             Author.schema
               ~description:
                 "How many bytes a Windows writer locks, from that offset."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "value",
                     Author.schema ~type_:[ Integer ] ~minimum:1.
                       ~maximum:4294967295. () );
                   ("docs", Author.schema ~type_:[ String ] ~pattern:"\\S" ());
                 ]
               ~required:[ "value"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:
         [
           "$comment";
           "document";
           "lock";
           "windowsLockOffsetHigh";
           "windowsLockLength";
         ]
       ~additional_properties:(Boolean_schema false) ())
