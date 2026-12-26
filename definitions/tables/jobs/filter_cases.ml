open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_filter_cases

let v =
  Author.table "jobs" "filter-cases" ~stamp
    {
      comment =
        "Whether a job matches a filter, as every implementation must answer \
         it: the Dispatcher choosing the next job a claim takes, and a party \
         checking a `job:queued` against its own claim before it asks. A \
         filter is a partial job description (JobFilter). A job matches when \
         every field the filter states equals the job's at the same path; what \
         the filter leaves out is not compared. `job` is the description as \
         `job:queued` carries it or as the queue holds it: its `jobType` and \
         its `params`. Each implementation runs every case and fails on a \
         difference. Add a case here before changing any of them.";
      cases =
        [
          {
            why = "a mark filter takes a mark job of its motivation";
            filter =
              `Assoc
                [
                  ("jobType", `String "mark");
                  ("params", `Assoc [ ("motivation", `String "tagging") ]);
                ];
            job =
              {
                job_type = Mark;
                params =
                  {
                    motivation = Some Tagging;
                    yields = None;
                    media_type = None;
                    schema_id = Some "irac";
                    categories = Some [ "Issue" ];
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = true;
          };
          {
            why = "a mark filter takes no mark job of another motivation";
            filter =
              `Assoc
                [
                  ("jobType", `String "mark");
                  ("params", `Assoc [ ("motivation", `String "tagging") ]);
                ];
            job =
              {
                job_type = Mark;
                params =
                  {
                    motivation = Some Highlighting;
                    yields = None;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = false;
          };
          {
            why = "a mark filter takes no yield job";
            filter =
              `Assoc
                [
                  ("jobType", `String "mark");
                  ("params", `Assoc [ ("motivation", `String "tagging") ]);
                ];
            job =
              {
                job_type = Yield;
                params =
                  {
                    motivation = None;
                    yields = Some Resource;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = Some "Ouranos";
                    storage_uri = Some "file://generated/ouranos.md";
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = false;
          };
          {
            why =
              "a yield filter takes a yield job that yields what it names, \
               whatever else that is asked to make";
            filter =
              `Assoc
                [
                  ("jobType", `String "yield");
                  ("params", `Assoc [ ("yields", `String "resource") ]);
                ];
            job =
              {
                job_type = Yield;
                params =
                  {
                    motivation = None;
                    yields = Some Resource;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = Some "Ouranos";
                    storage_uri = Some "file://generated/ouranos.md";
                    output_media_type = Some "application/pdf";
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = true;
          };
          {
            why = "a yield filter takes no mark job";
            filter =
              `Assoc
                [
                  ("jobType", `String "yield");
                  ("params", `Assoc [ ("yields", `String "resource") ]);
                ];
            job =
              {
                job_type = Mark;
                params =
                  {
                    motivation = Some Commenting;
                    yields = None;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = false;
          };
          {
            why =
              "a filter for texts takes a job for the text of a file of its \
               type";
            filter =
              `Assoc
                [
                  ("jobType", `String "yield");
                  ( "params",
                    `Assoc
                      [
                        ("yields", `String "anchored-text");
                        ("mediaType", `String "application/pdf");
                      ] );
                ];
            job =
              {
                job_type = Yield;
                params =
                  {
                    motivation = None;
                    yields = Some Anchored_text;
                    media_type = Some ();
                    schema_id = None;
                    categories = None;
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = true;
          };
          {
            why = "a filter for resources takes no job for a text";
            filter =
              `Assoc
                [
                  ("jobType", `String "yield");
                  ("params", `Assoc [ ("yields", `String "resource") ]);
                ];
            job =
              {
                job_type = Yield;
                params =
                  {
                    motivation = None;
                    yields = Some Anchored_text;
                    media_type = Some ();
                    schema_id = None;
                    categories = None;
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = false;
          };
          {
            why =
              "a filter for texts takes no job for a resource, though what is \
               made is a file of its type";
            filter =
              `Assoc
                [
                  ("jobType", `String "yield");
                  ( "params",
                    `Assoc
                      [
                        ("yields", `String "anchored-text");
                        ("mediaType", `String "application/pdf");
                      ] );
                ];
            job =
              {
                job_type = Yield;
                params =
                  {
                    motivation = None;
                    yields = Some Resource;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = Some "Ouranos";
                    storage_uri = Some "file://generated/ouranos.pdf";
                    output_media_type = Some "application/pdf";
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = false;
          };
          {
            why = "a filter's parameter the job does not state is no match";
            filter =
              `Assoc
                [
                  ("jobType", `String "mark");
                  ("params", `Assoc [ ("motivation", `String "tagging") ]);
                ];
            job =
              {
                job_type = Mark;
                params =
                  {
                    motivation = None;
                    yields = None;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = false;
          };
          {
            why = "a parameter the filter does not state is not compared";
            filter =
              `Assoc
                [
                  ("jobType", `String "mark");
                  ("params", `Assoc [ ("motivation", `String "commenting") ]);
                ];
            job =
              {
                job_type = Mark;
                params =
                  {
                    motivation = Some Commenting;
                    yields = None;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = Some "scholarly";
                    language = Some "de";
                    entity_types = None;
                    resource_id = None;
                  };
              };
            matches = true;
          };
          {
            why = "what the Dispatcher adds to a job it holds is not compared";
            filter =
              `Assoc
                [
                  ("jobType", `String "mark");
                  ("params", `Assoc [ ("motivation", `String "linking") ]);
                ];
            job =
              {
                job_type = Mark;
                params =
                  {
                    motivation = Some Linking;
                    yields = None;
                    media_type = None;
                    schema_id = None;
                    categories = None;
                    title = None;
                    storage_uri = None;
                    output_media_type = None;
                    tone = None;
                    language = None;
                    entity_types = Some [ "Person" ];
                    resource_id = Some "res-1";
                  };
              };
            matches = true;
          };
        ];
    }
