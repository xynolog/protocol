(* The archivist suite: one module for each file of cases, each its own
   worlds. *)

module Instrument = Instrument

let suite : Xynolog_conformance.Suite.t =
  {
    name = "archivist";
    workers = 4;
    tests =
      (fun implementations ->
        List.concat_map
          (fun tests -> tests implementations)
          [
            Accepts.tests;
            Anchored_text.tests;
            Annotations.tests;
            Boot.tests;
            Browse.tests;
            Choice.tests;
            Clone.tests;
            Conversations.tests;
            Environment.tests;
            Event_rules.tests;
            Events.tests;
            Fixture.tests;
            Folder.tests;
            Idempotency.tests;
            Instrument.tests;
            Jobs.tests;
            Observability.tests;
            Record.tests;
            Representations.tests;
            Resources.tests;
            Staging.tests;
            Vocabulary.tests;
          ]);
  }
