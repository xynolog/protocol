open Xynolog_protocol_schema

let resource = "resource"
let anchored_text = Anchored_text_fields.role

let v =
  Author.component "JobYield"
    (Author.schema
       ~description:
         "What a `yield` job yields. `resource`: a new resource, made from a \
          gathered context. `anchored-text`: the text of a resource that is \
          there, with the place of each word, which is added to it."
       ~type_:[ String ]
       ~enum:[ String_literal resource; String_literal anchored_text ]
       ())

(* The member beside a message's `jobType`, and what ties the two: a `yield`
   job's says what it yields, and a `mark` job yields nothing. *)
let beside_job_type =
  ( "yields",
    Author.schema ~ref_:(Author.ref v)
      ~description:"What the job yields. On a `yield` job, and on no other." ()
  )

let of_a_yield_job =
  let of_type job_type =
    [ ("jobType", Author.schema ~enum:[ String_literal job_type ] ()) ]
  in
  [
    Author.schema ~properties:(of_type "mark")
      ~not_:(Author.schema ~required:[ "yields" ] ())
      ();
    Author.schema ~properties:(of_type "yield") ~required:[ "yields" ] ();
  ]
