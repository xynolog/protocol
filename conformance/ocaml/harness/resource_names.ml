(* The names a resource may be given, and may not: a person gives one with an
   upload, to a command, or as the title of what a job is to make. The harness's
   own cases hold each of these to the schemas that say so. *)

(* As many code points as a name may have, and none of them in the basic plane:
   twice as many UTF-16 units, and four times as many bytes. *)
let longest = String.concat "" (List.init 1024 (fun _ -> "📚"))

(* What nobody may call a resource: why, the name, and how many code points its
   refusal says a name has at most, or at least. *)
let refused =
  [
    ("a name one code point too long", String.make 1025 'n', 1024);
    ("an empty name", "", 1);
  ]

(* Fail unless [text], the refusal of a name, says the [limit] it is past. *)
let says_the_limit what limit text =
  Check.that
    (Printf.sprintf "%s: its refusal says the limit, %d: %s" what limit text)
    (Check.matches_re (Printf.sprintf {|\b%d\b|} limit) text)
