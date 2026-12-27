(* The Steward suite: one module for each file of cases, each its own worlds. *)

let suite : Xynolog_conformance.Suite.t =
  {
    name = "steward";
    workers = 4;
    tests =
      (fun implementations ->
        List.concat_map
          (fun tests -> tests implementations)
          [ Again.tests; Counts.tests; Looks.tests; Pause.tests; Texts.tests ]);
  }
