open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Dispatcher_messages

let v =
  Author.table "dispatcher" "messages" ~stamp
    {
      comment =
        "The words of the dispatcher's own refusals (JOBS.md § Channels): for \
         each situation it refuses an operation in itself, the operation, the \
         `message` of the CommandError it replies with on the operation's \
         failure channel, and its `code` where it carries one, word for word. \
         A refusal the dispatcher relays carries the relayed words, not these: \
         a vocabulary read's failure (for an Archivist that is not connected, \
         definitions/tables/gateway/messages.ml's failure `peer-unavailable`), \
         and the store's error. A text's `{name}` is filled as the row's \
         `situation` says. `errors` is each error the dispatcher writes into a \
         job's record on its own, with its failure class.";
      refusals =
        [
          {
            name = "create-without-user";
            operation = "job:create";
            code = None;
            situation =
              "A `job:create` with no `_userId` (check 1). The gateway stamps \
               `_userId` on every frame it accepts, so only a frame that \
               reached the bus around it is refused so.";
            message = "_userId is required (injected by bus gateway)";
          };
          {
            name = "entity-type-not-registered";
            operation = "job:create";
            code = None;
            situation =
              "A `mark` linking job, or a `yield` job, naming entity types \
               that are not registered (checks 2 and 5): `{types}` is each \
               that is not, in the order the job names them, joined by `, `.";
            message = "Entity type not registered: {types}";
          };
          {
            name = "tag-schema-not-registered";
            operation = "job:create";
            code = None;
            situation =
              "A `mark` tagging job whose `schemaId` names no registered tag \
               schema (check 3): `{schemaId}` is the `schemaId`.";
            message = "Tag schema not registered: {schemaId}";
          };
          {
            name = "yield-parameter";
            operation = "job:create";
            code = None;
            situation =
              "A `yield` job that yields a resource, given parameters \
               GenerationJobParams does not name (check 4): `{params}` is \
               each, in the order the job gives them, joined by `, `.";
            message = "a yield job takes no parameter {params}";
          };
          {
            name = "not-a-worker";
            operation = "job:claim";
            code = Some Unauthorized;
            situation =
              "A `job:claim` whose `_roles` does not hold the worker role, \
               checked before the queue is consulted.";
            message =
              "job:claim refused: the caller is not a worker for this \
               knowledge base";
          };
          {
            name = "none-pending";
            operation = "job:claim";
            code = Some None_pending;
            situation =
              "A `job:claim` from a worker that no pending job matches: a \
               decline, not an error.";
            message = "No pending job matches the claim";
          };
          {
            name = "claim-without-user";
            operation = "job:claim";
            code = None;
            situation =
              "A `job:claim` from a worker with no `_userId`, checked after \
               the transition, which leaves the job `running`. The gateway \
               stamps `_userId` on every frame it accepts, so only a frame \
               that reached the bus around it is refused so.";
            message = "job:claim missing _userId (gateway injection)";
          };
          {
            name = "cancel-without-user";
            operation = "job:cancel-requested";
            code = None;
            situation =
              "A `job:cancel-requested` with no `_userId`, checked before the \
               queue is consulted: a request to cancel names who asks. The \
               gateway stamps `_userId` on every frame it accepts, so only a \
               frame that reached the bus around it is refused so.";
            message = "job:cancel-requested missing _userId (gateway injection)";
          };
          {
            name = "job-not-found";
            operation = "job:status-requested";
            code = Some Not_found;
            situation =
              "A `job:status-requested` naming a job the queue holds no record \
               of, never created or deleted by retention, or one it keeps no \
               longer and has yet to delete.";
            message = "Job not found";
          };
          {
            name = "list-not-sent";
            operation = "job:list-requested";
            code = None;
            situation =
              "A page of a `job:list-requested` that could not be sent, once \
               the transport gives up: `{why}` is why.";
            message = "The page could not be sent: {why}";
          };
        ];
      errors =
        [
          {
            name = "presumed-dead";
            situation =
              "The dead-worker sweep's, for a running job with no write for \
               `staleRunningMs`: `{minutes}` is `staleRunningMs` divided by \
               60000, as the shortest decimal that reads back as that number, \
               with no `.0` when it is whole.";
            error =
              "worker presumed dead — no progress within {minutes} minutes";
            failure_class = Transient;
          };
          {
            name = "text-failed";
            situation =
              "A pending job that needs its resource's text, where the job \
               that was to make the text failed, and none is asked for again \
               now: `{jobId}` is that job, and `{error}` its error.";
            error =
              "The resource has no text: job {jobId}, which was to make it, \
               failed: {error}";
            failure_class = Deterministic;
          };
          {
            name = "text-cancelled";
            situation =
              "A pending job that needs its resource's text, where the job \
               that was to make the text was cancelled: `{jobId}` is that job.";
            error =
              "The resource has no text: job {jobId}, which was to make it, \
               was cancelled";
            failure_class = Deterministic;
          };
          {
            name = "text-not-left";
            situation =
              "A pending job that needs its resource's text, where the job \
               that was to make the text completed, and the resource has \
               neither a text of its display's bytes nor a decline: `{jobId}` \
               is that job.";
            error =
              "The resource has no text: job {jobId}, which was to make it, \
               completed and left none";
            failure_class = Deterministic;
          };
          {
            name = "text-archived";
            situation =
              "A pending job that needs its resource's text, where the \
               resource is archived, has none, and no job for one is open.";
            error =
              "The resource has no text, and is archived: none is made for an \
               archived resource";
            failure_class = Deterministic;
          };
        ];
    }
