open Xynolog_protocol_schema

(* One part of a knowledge base's domain, as a pattern writes it: letters,
   digits, `.`, `-`, `_` and escapes, and neither `.` nor `..`. An escape is `%`
   and two hexadecimal digits in upper case, and never of a character that is
   written as itself, nor of `~`, which no DID holds: RFC 3986's unreserved
   characters, which a URL library may unescape. *)
let part =
  let escape = "%([0189A-F][0-9A-F]|2[0-9A-CF]|3[A-F]|40|5[B-E]|60|7[B-DF])" in
  let run = "[A-Za-z0-9._-]*" in
  "(\\.{0,2}([A-Za-z0-9_-]|" ^ escape ^ ")|\\.{3})" ^ run ^ "(" ^ escape ^ run
  ^ ")*"

(* The pattern of a knowledge base's domain by itself. *)
let domain = "^" ^ part ^ "(:" ^ part ^ ")*$"

let v =
  Author.component "KbDid"
    (Author.schema
       ~description:
         "A knowledge base's DID: `did:web:` and its domain, whose parts `:` \
          separates. What a knowledge base reports of itself: the knowledge \
          base a service's health names, and the one a client connected to. It \
          has one spelling. A part is ASCII letters, digits, `.`, `-` and `_`, \
          written as themselves, and any other code point percent-encoded in \
          upper case, but for `~`, which no DID holds; and none is empty, `.` \
          or `..`. So nothing that normalizes a URL changes one, and two are \
          the same knowledge base's only when they are the same code points."
       ~type_:[ String ]
       ~pattern:("^did:web(:" ^ part ^ ")+$")
       ())
