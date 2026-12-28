open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Gateway_messages

let v =
  Author.table "gateway" "messages" ~stamp
    {
      comment =
        "The words of the gateway's own refusals (TRANSPORT-HTTP.md § Errors): \
         for each situation it refuses a request in itself, the status, the \
         ErrorResponse's (or LimitRefusal's) `error`, and its `code` and \
         `hint` where it carries them, word for word. A refusal the gateway \
         relays from the Archivist carries the Archivist's words, not these, \
         and a refusal of one of these situations carries no other text. A \
         text's `{name}` is filled as the row's `situation` says. What the \
         gateway logs of a refusal is its own: a refused token is told only \
         that it was refused, and its log says why. `failures` is each failure \
         frame the gateway delivers itself on the stream of the client whose \
         request it answers, in place of an answer nobody can give. \
         `challenges` is the `WWW-Authenticate` of each 401, in the form the \
         Unauthorized response states; a 429 that replaces a 401 carries none.";
      messages =
        [
          {
            name = "no-credential";
            status = 401;
            code = None;
            situation =
              "A protected operation, asked with no credential: no \
               `Authorization` header, a scheme that is not `Bearer`, a \
               `Bearer` with no token, or a media token anywhere it is not \
               accepted.";
            error = "Unauthorized";
            hint =
              Some
                "Authentication required: send an `Authorization: Bearer \
                 <token>` header. A raw browser navigation to a protected \
                 resource is unauthenticated.";
          };
          {
            name = "refused-token";
            status = 401;
            code = None;
            situation = "A bearer token the gateway does not accept.";
            error = "Invalid token";
            hint = None;
          };
          {
            name = "refused-media-token";
            status = 401;
            code = None;
            situation =
              "A media token `GET /api/resources/{id}` does not accept: \
               expired, of another knowledge base, of another resource, of \
               another file than the read names or on a read that names none, \
               or not one.";
            error = "Invalid media token";
            hint = None;
          };
          {
            name = "refusal-rate";
            status = 429;
            code = Some "refusal-rate";
            situation =
              "Any of the 401s above, once the refusals its holder has had \
               have used their allowance.";
            error =
              "The credential was refused, and its holder's refused requests \
               have used their allowance";
            hint = None;
          };
          {
            name = "not-json";
            status = 400;
            code = None;
            situation =
              "An operation whose body is JSON, given one that is not.";
            error = "The body is not JSON";
            hint = None;
          };
          {
            name = "no-idempotency-key";
            status = 400;
            code = None;
            situation =
              "An operation that requires an `Idempotency-Key`, asked without \
               one.";
            error = "The request carries no Idempotency-Key";
            hint = None;
          };
          {
            name = "idempotency-key-not-text";
            status = 400;
            code = None;
            situation =
              "An `Idempotency-Key` with a character that is not visible ASCII.";
            error =
              "The Idempotency-Key is not text: only visible ASCII characters";
            hint = None;
          };
          {
            name = "idempotency-key-length";
            status = 400;
            code = None;
            situation =
              "An `Idempotency-Key` shorter or longer than its parameter \
               allows: `{minLength}` and `{maxLength}` are its schema's.";
            error =
              "The Idempotency-Key must be {minLength} to {maxLength} \
               characters";
            hint = None;
          };
          {
            name = "not-an-id";
            status = 400;
            code = None;
            situation =
              "An upload to a conversation or a turn whose id in the path is \
               not one: `{name}` is the path's parameter, `conversationId` or \
               `turnId`. The Archivist is not asked.";
            error = "{name} is not an id";
            hint = None;
          };
          {
            name = "unknown-channel";
            status = 400;
            code = None;
            situation =
              "An emit on a channel the bus registry does not register: \
               `{channel}` is the one it named.";
            error = "Unknown channel: {channel}";
            hint = None;
          };
          {
            name = "not-emitted";
            status = 400;
            code = None;
            situation =
              "An emit on a channel no principal may emit through the gateway: \
               one that never leaves a process, or one the gateway publishes \
               itself (the bus registry's `mayEmit`). `{channel}` is the one \
               it named.";
            error = "{channel} is not emitted through the gateway";
            hint = None;
          };
          {
            name = "emit-forbidden";
            status = 403;
            code = None;
            situation =
              "An emit on a channel only a principal holding a role may emit, \
               by one whose token does not carry it (the bus registry's \
               `mayEmit`): `{channel}` is the channel, and `{role}` the role.";
            error = "Only a principal holding {role} may emit {channel}";
            hint = None;
          };
          {
            name = "invalid-payload";
            status = 400;
            code = None;
            situation =
              "An emit whose payload its channel's schema refuses: `{channel}` \
               is the channel, and `{problems}` each refusal, as `<the JSON \
               Pointer of what is refused, or root>: <the refusal>`, joined by \
               `; `. A member that is missing, or that its object may not \
               have, is refused of the object, and the refusal names the \
               member. Where a schema is one of several, the refusals are \
               those of the one the value says it is. An object says it by the \
               member the schema's `discriminator` names; where that member is \
               missing, or says none of them, that is the one refusal. Any \
               other value says it by what it is and holds: one of the several \
               is ruled out by the value's JSON type, by a member of the value \
               that it has not and another has, and by what a member holds, \
               where it refuses that and another takes it. Where none is left, \
               or more than one, the one refusal is that the value is none of \
               them.";
            error = "Invalid payload for {channel}: {problems}";
            hint = None;
          };
          {
            name = "correlation-without-client";
            status = 400;
            code = None;
            situation =
              "An emit that carries a `correlationId` and no `clientId`: \
               `{channel}` is its channel.";
            error =
              "clientId is required to emit {channel} with a correlationId";
            hint = None;
          };
          {
            name = "no-subscription";
            status = 400;
            code = None;
            situation =
              "A subscription with no global channel and no scoped entry.";
            error = "At least one global channel or scoped entry is required";
            hint = None;
          };
          {
            name = "duplicate-scope";
            status = 400;
            code = None;
            situation =
              "A subscription whose `scoped` names one scope twice: `{scope}` \
               is that scope.";
            error = "duplicate scope \"{scope}\" in matrix";
            hint = None;
          };
          {
            name = "not-found";
            status = 404;
            code = None;
            situation =
              "A path the gateway does not serve, or a method a path it serves \
               does not take.";
            error = "Not found";
            hint = None;
          };
          {
            name = "resource-not-found";
            status = 404;
            code = Some "resource";
            situation =
              "A resource the knowledge base does not hold: an `{id}` that is \
               no ResourceId, one the Archivist holds no view of, or one whose \
               bytes the Archivist answers it does not hold the resource of.";
            error = "Resource not found";
            hint = None;
          };
          {
            name = "conversation-not-found";
            status = 404;
            code = None;
            situation =
              "A conversation the knowledge base does not hold: a \
               `{conversationId}` that is no ConversationId, or one the \
               Archivist answers it does not hold.";
            error = "Conversation not found";
            hint = None;
          };
          {
            name = "run-not-found";
            status = 404;
            code = None;
            situation =
              "A run a conversation the knowledge base holds does not have: a \
               `{runId}` that is no RunId, or one the Archivist answers the \
               conversation does not have.";
            error = "Run not found";
            hint = None;
          };
          {
            name = "representation-not-found";
            status = 404;
            code = Some "representation";
            situation =
              "A resource the knowledge base holds, whose bytes the Archivist \
               answers it does not hold, or which has no representation with \
               the `checksum` asked for.";
            error = "Resource representation not found";
            hint = None;
          };
          {
            name = "correlation-claimed";
            status = 409;
            code = None;
            situation =
              "An emit whose `correlationId` another client has claimed: \
               `{correlationId}` is it.";
            error = "correlationId {correlationId} is already claimed";
            hint = None;
          };
          {
            name = "too-large";
            status = 413;
            code = None;
            situation =
              "A body larger than its operation's `maxBodyBytes`, which \
               `{maxBodyBytes}` is.";
            error =
              "The body is larger than {maxBodyBytes} bytes, this operation's \
               maxBodyBytes";
            hint = None;
          };
          {
            name = "idempotency-key-reused";
            status = 422;
            code = Some "unprocessable";
            situation =
              "An emit sent again under its `Idempotency-Key` with another \
               body.";
            error = "This Idempotency-Key was first sent with another body";
            hint = None;
          };
          {
            name = "emit-rate";
            status = 429;
            code = Some "emit-rate";
            situation = "An emit past its principal's emit-rate bucket.";
            error = "This principal's emits have used its bucket";
            hint = None;
          };
          {
            name = "unanswered-requests";
            status = 429;
            code = Some "unanswered-requests";
            situation =
              "A request on the bus past its client's unanswered requests: \
               `{max}` is the most it may hold.";
            error =
              "client has {max} unanswered requests; retry when one settles";
            hint = None;
          };
          {
            name = "streams";
            status = 429;
            code = Some "streams";
            situation =
              "A subscription past the streams its principal may hold.";
            error = "This principal holds as many streams as it may";
            hint = None;
          };
          {
            name = "internal";
            status = 500;
            code = None;
            situation = "A fault of the gateway's own; its log says what.";
            error = "Internal server error";
            hint = None;
          };
          {
            name = "content-store-unavailable";
            status = 503;
            code = None;
            situation =
              "A read or an upload the Archivist did not answer as its API \
               states: it could not be reached, it did not answer in time, it \
               refused the gateway, or it answered what its API does not; or \
               the gateway could not get its own service token to ask it with.";
            error = "Content store unavailable";
            hint = None;
          };
          {
            name = "plane-unavailable";
            status = 503;
            code = None;
            situation =
              "An emit, or anything that reads or writes a table the replicas \
               share, while the signal plane's broker is not connected.";
            error =
              "The signal plane is unavailable: its broker is not connected";
            hint = None;
          };
          {
            name = "capacity";
            status = 503;
            code = Some "capacity";
            situation =
              "A subscription past the queued bytes the gateway can hold.";
            error = "The gateway holds as many queued bytes as it can";
            hint = None;
          };
        ];
      failures =
        [
          {
            name = "peer-unavailable";
            code = "peer-unavailable";
            situation =
              "A request on the bus that no subscriber answers: `{channel}` is \
               the request's channel. Its payload carries no stamp.";
            message =
              "No subscriber for {channel}: the service that answers it is not \
               connected";
          };
        ];
      challenges =
        {
          no_credential =
            "Bearer \
             resource_metadata=\"{origin}/.well-known/oauth-protected-resource\"";
          refused =
            "Bearer error=\"invalid_token\", \
             resource_metadata=\"{origin}/.well-known/oauth-protected-resource\"";
        };
    }
