open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Dispatcher_messages

let v =
  Author.table "dispatcher" "messages" ~stamp
    {
      comment =
        "The words of the dispatcher's own refusals (JOBS.md § Channels): for \
         each situation it refuses an operation in itself, the operations, the \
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
            name = "without-user";
            operations =
              [
                "job:create";
                "job:take";
                "job:claim";
                "job:settle";
                "job:cancel-requested";
                "job:register-workers";
              ];
            code = None;
            situation =
              "A request with no `_userId`, refused before anything else is \
               looked at: each of these says who asks. The gateway stamps \
               `_userId` on every frame it accepts, so only a frame that \
               reached the bus around it is refused so. `{operation}` is the \
               request's channel.";
            message = "{operation} missing _userId (gateway injection)";
          };
          {
            name = "entity-type-not-registered";
            operations = [ "job:create"; "job:ask" ];
            code = None;
            situation =
              "A `mark` linking job, or a `yield` job, naming entity types \
               that are not registered (checks 2 and 5): `{types}` is each \
               that is not, in the order the job names them, joined by `, `.";
            message = "Entity type not registered: {types}";
          };
          {
            name = "tag-schema-not-registered";
            operations = [ "job:create"; "job:ask" ];
            code = None;
            situation =
              "A `mark` tagging job whose `schemaId` names no registered tag \
               schema (check 3): `{schemaId}` is the `schemaId`.";
            message = "Tag schema not registered: {schemaId}";
          };
          {
            name = "yield-parameter";
            operations = [ "job:create"; "job:ask" ];
            code = None;
            situation =
              "A `yield` job that yields a resource, given parameters \
               GenerationJobParams does not name (check 4): `{params}` is \
               each, in the order the job gives them, joined by `, `.";
            message = "a yield job takes no parameter {params}";
          };
          {
            name = "job-too-large";
            operations = [ "job:create"; "job:ask"; "job:settle" ];
            code = None;
            situation =
              "A job that no message could carry to its holder, with its \
               `context` and with all it can gain by its end (check 6). And a \
               `job:settle` that says a job is completed, with a result that \
               the job has no room for.";
            message = "The job is too large to be told of";
          };
          {
            name = "none-pending";
            operations = [ "job:claim" ];
            code = Some None_pending;
            situation =
              "A `job:claim` for a worker that takes none of the jobs that \
               wait: a decline, not an error.";
            message = "No pending job matches the claim";
          };
          {
            name = "not-registered";
            operations = [ "job:claim" ];
            code = Some Not_registered;
            situation =
              "A `job:claim` for a worker that its account has not registered, \
               or no longer.";
            message = "The worker is not registered";
          };
          {
            name = "job-not-found";
            operations =
              [
                "job:status-requested";
                "job:take";
                "job:settle";
                "job:cancel-requested";
              ];
            code = Some Not_found;
            situation =
              "A request naming a job the queue holds no record of, never \
               created or let go of, or one it keeps no longer and has yet to \
               delete.";
            message = "Job not found";
          };
          {
            name = "result-of-another";
            operations = [ "job:settle" ];
            code = None;
            situation =
              "A `job:settle` that says a job is completed, with the result of \
               another kind of job than it is.";
            message = "The result is another kind of job's";
          };
          {
            name = "no-answer-in-time";
            operations =
              [ "job:take"; "job:claim"; "job:settle"; "job:cancel-requested" ];
            code = Some Peer_unavailable;
            situation =
              "The Archivist did not answer in time, or the queue's own store \
               did not: `{who}` is `Archivist` or `queue's store`. Where the \
               Archivist answers that it cannot write, the refusal has this \
               code and the Archivist's words.";
            message = "The {who} did not answer in time";
          };
          {
            name = "list-not-sent";
            operations = [ "job:list-requested" ];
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
            name = "given-back-once-made";
            situation =
              "Whoever held a job that makes a resource gave it back, with no \
               stop asked for, once its resource was made. Nobody else could \
               make it again, or finish it.";
            error = "The job was given back after its resource was made";
            failure_class = Deterministic;
          };
        ];
    }
