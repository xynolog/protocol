(* Every gate that holds what the harness works out, or looks up, to the
   table in definitions/tables that states it, each by that table. A ported case
   meets its gate on first use; harness-test runs each one alone, with no
   manifest and no store, so a gate fails where Protocol changes and not
   only in the suite whose case first meets it. *)

let gates =
  [
    ( "definitions/tables/archivist/shard_cases.ml",
      fun () -> Lazy.force Archivist_world.shards_checked );
    ( "definitions/tables/archivist/example_cases.ml",
      fun () -> Lazy.force Knowledge_base_folder.example_checked );
    ( "definitions/tables/archivist/accept_cases.ml",
      fun () -> Lazy.force Accept.cases_checked );
    ( "definitions/tables/graph/database_cases.ml",
      fun () -> Lazy.force Neo4j.databases_checked );
    ( "definitions/tables/graph/codec_cases.ml",
      fun () -> Lazy.force Graph_codec.cases_checked );
    ( "definitions/tables/bus/event_id_cases.ml",
      fun () -> Lazy.force Bus_stream.ids_checked );
    ( "definitions/tables/jobs/id_cases.ml",
      fun () -> Lazy.force Asked_jobs.ids_checked );
    ( "definitions/tables/steward/id_cases.ml",
      fun () -> Lazy.force Rule_jobs.ids_checked );
    ( "definitions/tables/text/unpack_cases.ml",
      fun () -> Lazy.force Page_anchored_text.cases_checked );
    ( "definitions/tables/text/anchored_text_cases.ml",
      fun () -> Lazy.force Page_anchored_text.taking_checked );
    ( "definitions/tables/vectors/payload_cases.ml's qdrantId",
      fun () -> Lazy.force Qdrant.ids_checked );
    ( "definitions/tables/principals/cases.ml",
      fun () -> ignore (Lazy.force Protocol.principals_checked) );
    ( "definitions/tables/kb_identity/cases.ml",
      fun () -> ignore (Protocol.kb_identity Protocol.suite_kb : Protocol.kb) );
    ( "the gateway document's bearerAuth roles and claims",
      fun () ->
        List.iter
          (fun declared -> ignore (declared () : string))
          [ Protocol.service_role; Protocol.kind_claim; Protocol.agent_kind ] );
  ]
