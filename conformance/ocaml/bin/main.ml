open Xynolog_conformance

let () =
  if Reader_standin.is_one () then Reader_standin.run ()
  else
    Suite.run
      [
        Gateway_suite.suite;
        Dispatcher_suite.suite;
        Steward_suite.suite;
        Librarian_suite.suite;
        Archivist_suite.suite;
        Smelter_suite.suite;
        Worker_service_suite.suite;
        Weaver_suite.suite;
        Sdk_suite.suite;
        Worker_suite.suite;
      ]
