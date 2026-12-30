(* A file of a resource, in a case that is not about its bytes. *)

(* Its checksum, as its Representation has it: [digit], over and over. *)
let checksum digit : string * Yojson.Safe.t =
  ("checksum", `String (String.make 64 digit))
