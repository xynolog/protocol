open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Bus_reply_bounds

let v =
  Author.table "bus" "reply-bounds" ~stamp
    {
      comment =
        "How large each answer on the bus can be. A bus message is bounded by \
         its question: an answer whose size follows a document or a collection \
         is read over HTTP. Every list or map an operation's reply carries is \
         bounded by its own schema (`maxItems`, `maxProperties`), or is named \
         here: `by` a member of the request (an array, so the answer is no \
         larger than what was asked, or an integer with a `maximum`), named by \
         the members it is within and its own, joined by dots; as one the \
         operation `never` states, saying why, where its reply's schema is \
         another operation's too; or as one that `grows`, saying with what. A \
         `grows` entry is an answer not yet bounded. Lists inside a resource's \
         descriptor or an annotation are the record's, bounded by the write \
         that made them, and are not walked. The compiler in compiler/ holds \
         the registry to this table both ways: a list it names that is gone or \
         bounded fails, and so does a reply's list it does not name.";
      replies =
        [
          ( "browse:resources-requested",
            [
              ( "response.resources",
                Grows
                  {
                    grows =
                      "with the knowledge base: a page whose `limit` states no \
                       maximum";
                  } );
            ] );
          ( "browse:conversations-requested",
            [ ("response.conversations", By { by = "limit" }) ] );
          ( "browse:annotation-history-requested",
            [
              ( "response.events",
                Grows { grows = "with the annotation's history" } );
            ] );
          ( "browse:events-requested",
            [
              ( "response.events",
                Grows
                  {
                    grows =
                      "with the resource's history: the request's `limit` \
                       states no maximum";
                  } );
            ] );
          ( "browse:entity-types-requested",
            [
              ( "response.entityTypes",
                Grows { grows = "with the knowledge base's entity types" } );
            ] );
          ( "browse:tag-schemas-requested",
            [
              ( "response.tagSchemas",
                Grows { grows = "with the knowledge base's tag schemas" } );
            ] );
          ( "browse:engines-requested",
            [
              ( "response.engines",
                Grows { grows = "with the knowledge base's engines" } );
            ] );
          ( "browse:profiles-requested",
            [
              ( "response.profiles",
                Grows
                  {
                    grows =
                      "with whom the knowledge base knows by name, where the \
                       request states no `dids`";
                  } );
            ] );
          ( "browse:directory-requested",
            [
              ( "response.entries",
                Grows { grows = "with one directory of the working tree" } );
            ] );
          ( "gather:requested",
            [
              ( "response.semanticContext.excludedEntityTypes",
                Never
                  {
                    never =
                      "since a gather around an annotation excludes no entity \
                       type";
                  } );
            ] );
          ( "gather:resource-requested",
            [
              ( "response.semanticContext.excludedEntityTypes",
                By { by = "options.excludeEntityTypes" } );
            ] );
          ( "gather:referenced-by-requested",
            [ ("response.referencedBy", By { by = "limit" }) ] );
          ( "gather:limits-requested",
            [
              ( "response.limits",
                Grows
                  { grows = "with the engines the service holds a client for" }
              );
            ] );
          ( "match:limits-requested",
            [
              ( "response.limits",
                Grows
                  { grows = "with the engines the service holds a client for" }
              );
            ] );
          ( "job:status-requested",
            [
              ( "response.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.result.byCategory",
                Grows { grows = "with the tagging job's categories" } );
            ] );
          ("job:list-requested", [ ("response.jobs", By { by = "limit" }) ]);
          ( "job:create",
            [
              ( "response.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.result.byCategory",
                Grows { grows = "with the tagging job's categories" } );
            ] );
          ( "job:ask",
            [
              ( "response.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.result.byCategory",
                Grows { grows = "with the tagging job's categories" } );
            ] );
          ( "job:claim",
            [
              ( "response.job.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.job.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.job.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.job.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.context.semanticContext.excludedEntityTypes",
                Never
                  {
                    never =
                      "since a job's context is gathered around an annotation, \
                       which excludes no entity type";
                  } );
            ] );
          ( "job:take",
            [
              ( "response.job.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.job.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.job.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.job.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.job.result.byCategory",
                Grows { grows = "with the tagging job's categories" } );
              ( "response.context.semanticContext.excludedEntityTypes",
                Never
                  {
                    never =
                      "since a job's context is gathered around an annotation, \
                       which excludes no entity type";
                  } );
            ] );
          ( "job:settle",
            [
              ( "response.job.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.job.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.job.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.job.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.job.result.byCategory",
                Grows { grows = "with the tagging job's categories" } );
            ] );
          ( "job:cancel-requested",
            [
              ( "response.job.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.job.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.job.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.job.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.job.result.byCategory",
                Grows { grows = "with the tagging job's categories" } );
            ] );
          ( "job:register-workers",
            [
              ("response.held", Grows { grows = "with the account's workers" });
            ] );
          ( "job:workers-requested",
            [
              ( "response.accounts",
                Grows { grows = "with the accounts that take jobs" } );
            ] );
          ( "mark:commit",
            [ ("response.annotationIds", By { by = "annotations" }) ] );
          ("match:search-requested", [ ("response", By { by = "limit" }) ]);
          ( "match:resources-requested",
            [ ("response.resources", By { by = "limit" }) ] );
        ];
    }
