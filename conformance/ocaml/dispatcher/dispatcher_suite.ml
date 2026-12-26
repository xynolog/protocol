(* The dispatcher suite: one module for each file of cases, each its own
   worlds. *)

module Instrument = Instrument

let suite : Xynolog_conformance.Suite.t =
  {
    name = "dispatcher";
    workers = 4;
    tests =
      (fun implementations ->
        List.concat_map
          (fun tests -> tests implementations)
          [
            Again.tests;
            Announce.tests;
            Ask.tests;
            Boot.tests;
            Cancel.tests;
            Claim.tests;
            Clocks.tests;
            Create.tests;
            Environment.tests;
            Instrument.tests;
            Lifecycle.tests;
            Observability.tests;
            Order.tests;
            Progress.tests;
            Record.tests;
            Restart.tests;
            Settle.tests;
            Status.tests;
            Take.tests;
            Waits.tests;
            Workers.tests;
          ]);
  }
