open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Bus_reply_bounds

let v =
  Author.table "bus" "reply-bounds" ~stamp
    {
      comment =
        "AUTHORITY for how large each answer on the bus can be. A bus message \
         is bounded by its question: an answer whose size follows a document \
         or a collection is read over HTTP. Every list or map an operation's \
         reply carries is bounded by its own schema (`maxItems`, \
         `maxProperties`), or is named here: `by` a member of the request (an \
         array, so the answer is no larger than what was asked, or an integer \
         with a `maximum`), or as one that `grows`, saying with what. A \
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
            [ ("response.profiles", By { by = "dids" }) ] );
          ( "browse:directory-requested",
            [
              ( "response.entries",
                Grows { grows = "with one directory of the working tree" } );
            ] );
          ( "gather:requested",
            [
              ( "response.focus.suggestedReferences",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.focus.content.related",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.graph.nodes",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.graph.edges",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.semanticContext.similar",
                Grows { grows = "with the passages the recall ranks" } );
              ( "response.semanticContext.excludedEntityTypes",
                Grows { grows = "with the entity types the recall excluded" } );
              ( "response.metadata.entityTypes",
                Grows { grows = "with the focal anchor's entity types" } );
              ( "response.metadata.entityTypeFrequencies",
                Grows { grows = "with the knowledge base's entity types" } );
            ] );
          ( "gather:resource-requested",
            [
              ( "response.focus.suggestedReferences",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.focus.content.related",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.graph.nodes",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.graph.edges",
                Grows { grows = "with the focus's neighbourhood in the graph" }
              );
              ( "response.semanticContext.similar",
                Grows { grows = "with the passages the recall ranks" } );
              ( "response.semanticContext.excludedEntityTypes",
                Grows { grows = "with the entity types the recall excluded" } );
              ( "response.metadata.entityTypes",
                Grows { grows = "with the focal anchor's entity types" } );
              ( "response.metadata.entityTypeFrequencies",
                Grows { grows = "with the knowledge base's entity types" } );
            ] );
          ( "gather:referenced-by-requested",
            [
              ( "response.referencedBy",
                Grows
                  {
                    grows =
                      "with the annotations elsewhere that refer to the \
                       resource";
                  } );
            ] );
          ( "gather:limits-requested",
            [
              ( "response.limits",
                Grows
                  { grows = "with the engines the service holds a client for" }
              );
            ] );
          ( "job:limits-requested",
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
              ( "response.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.progress.requestParams",
                Grows { grows = "with the job's parameters" } );
              ( "response.result.byCategory",
                Grows { grows = "with the tagging job's categories" } );
            ] );
          ( "job:claim",
            [
              ( "response.metadata.completedUnits",
                Grows { grows = "with the units the job has finished" } );
              ( "response.metadata.unitCursors",
                Grows { grows = "with the units the job has begun" } );
              ( "response.params.schema.tags",
                Grows { grows = "with the tag schema's tags" } );
              ( "response.progress.completedItems",
                Grows { grows = "with the items the job has finished" } );
              ( "response.progress.requestParams",
                Grows { grows = "with the job's parameters" } );
            ] );
          ( "mark:commit",
            [ ("response.annotationIds", By { by = "annotations" }) ] );
          ("match:search-requested", [ ("response", By { by = "limit" }) ]);
          ( "match:resources-requested",
            [ ("response.resources", By { by = "limit" }) ] );
        ];
    }
