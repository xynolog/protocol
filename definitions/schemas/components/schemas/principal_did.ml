open Xynolog_protocol_schema

(* A subject, percent-encoded as ECMAScript's encodeURIComponent does it, as a
   pattern writes it: letters, digits and the punctuation it leaves, and an
   escape of anything else. *)
let subject =
  let escape = "%([0189A-F][0-9A-F]|2[02-6BCF]|3[A-F]|40|5[B-E]|60|7[B-DF])" in
  let plain = "[A-Za-z0-9._!~*'()-]" in
  "(" ^ plain ^ "|" ^ escape ^ ")" ^ plain ^ "*(" ^ escape ^ plain ^ "*)*"

(* A principal's DID, as a pattern writes it inside another. *)
let did = "did:web(:" ^ Kb_did.part ^ ")+:(users|agents):" ^ subject

let v =
  Author.component "PrincipalDid"
    (Author.schema
       ~description:
         "A principal's DID, a person's or an agent's: `did:web:`, the domain \
          of the knowledge base that named them, `:users:` or `:agents:`, and \
          their subject, percent-encoded. It is as the gateway writes it \
          (definitions/tables/principals/cases.ml), so it has one spelling, \
          and a link that ends in one has one too. A `UserId` is any DID that \
          did something, and a knowledge base's own is one of those; this is \
          the DID of somebody it has a log of."
       ~type_:[ String ]
       ~pattern:("^" ^ did ^ "$")
       ())
