(* What becomes of a request to the control API, which Lean states (lean/), as
   contract/LAUNCHER-CONTROL.md shows it. A module of Lean's is read here as
   text, so nothing here needs Lean.

   - What each of [modules] has after its [Lean_text.mark] is a block of the
     page.
   - A theorem of [proofs] whose doc comment begins in bold is a row of what
     follows from those: the comment, and the theorem's name.

   The page has each as it is printed here, and no other block in Lean's
   notation. *)

open Lean_text

let protocol = "contract/LAUNCHER-CONTROL.md"

let modules =
  [ "lean/Xynolog/Control/Calls.lean"; "lean/Xynolog/Control/Turns.lean" ]

let proofs = "lean/Xynolog/Proofs/Control/Turns.lean"

(* Each part of the page that shows what lean/ says, under the repository's
   [root], by what it is. *)
let printed ~root =
  let ( let* ) = Result.bind in
  let* modules =
    Spec.all
      (List.map
         (fun file -> Result.map (fun text -> (file, text)) (read ~root file))
         modules)
  in
  let* blocks = Spec.all (List.map (blocks protocol) modules) in
  let* proved = read ~root proofs in
  Ok
    (List.concat blocks
    @ [
        ( "what is proved",
          table [ "What is so"; "Proved as" ] (promises (proofs, proved)) );
      ])

let contract ~root =
  match printed ~root with
  | Error refusals -> refusals
  | Ok printed -> unshown ~root protocol printed
