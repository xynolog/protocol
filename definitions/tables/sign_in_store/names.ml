open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Sign_in_store_names

let v =
  Author.table "sign-in-store" "names" ~stamp
    {
      comment =
        "The names of the store's files in <stateDir> \
         (definitions/schemas/sign_in_store/README.md, Where it is), and where \
         on its lock a Windows writer locks (Writing it), which every writer, \
         and the launcher, generates. A name or an offset restated in each \
         language is one that differs in one of them unseen.";
      document =
        {
          value = "tokens.json";
          docs =
            "The store's file in the launcher's state home, beside its lock.";
        };
      lock =
        {
          value = "tokens.lock";
          docs =
            "The file every writer of the store locks, beside the store, from \
             before its read until after its rename.";
        };
      windows_lock_offset_high =
        {
          value = 0x40000000;
          docs =
            "The high 32 bits of the offset of the first byte of the lock a \
             Windows writer locks, whose low 32 bits are 0: far past anything \
             a lock file holds, so a writer that locks the whole file holds it \
             too.";
        };
      windows_lock_length =
        {
          value = 1;
          docs =
            "How many bytes of the lock, from that offset, a Windows writer \
             locks.";
        };
    }
