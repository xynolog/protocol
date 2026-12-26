open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Errors_codes

let v =
  Author.table "errors" "codes" ~stamp
    {
      comment =
        "The error codes a Xynolog client reports. Every SDK generates its \
         code types and its classifiers from this table, so a code means one \
         thing in every language. A code belongs here only when something \
         produces it: a member nothing emits promises a distinction the system \
         does not make.";
      bus_request =
        {
          docs =
            "Why a bus request did not resolve. Some members restate a failure \
             the answering peer declared on the wire (`wire` names its \
             `CommandError.code`); the rest are facts only the requesting side \
             knows, which is why this vocabulary and the wire's stay separate.";
          unrecognized_failure = "bus.rejected";
          codes =
            [
              {
                code = "bus.timeout";
                docs = "No reply arrived within the time the request allowed.";
                wire = None;
              };
              {
                code = "bus.rejected";
                docs =
                  "The peer answered with a failure that states no code, or \
                   one CommandError does not list, which is read as none.";
                wire = None;
              };
              {
                code = "bus.closed";
                docs =
                  "The bus stopped before a reply came: its client was \
                   disposed, or its transport closed. A held job's commit \
                   fails so too, when the job is settled or its worker stops \
                   before the record has answered.";
                wire = None;
              };
              {
                code = "bus.not-found";
                docs =
                  "The peer says that what it was asked for is not there: a \
                   resource, or an annotation, its knowledge base does not \
                   have, or a job the queue has no record of.";
                wire = Some Not_found;
              };
              {
                code = "bus.unsubscribed";
                docs =
                  "THIS transport is not subscribed to the reply channel: a \
                   local misconfiguration, caught before emitting. Not to be \
                   confused with `bus.peer-unavailable`, which is the opposite \
                   end.";
                wire = None;
              };
              {
                code = "bus.peer-unavailable";
                docs =
                  "The service that answers this channel is not connected. \
                   Transient by nature, a peer still starting, and therefore \
                   the one failure on this list worth retrying.";
                wire = Some Peer_unavailable;
              };
              {
                code = "bus.unauthorized";
                docs =
                  "The peer says this caller may not do what it asked: \
                   authenticated, not permitted. Retrying under the same \
                   credential cannot succeed, so a consumer surfaces it and \
                   never spins on it.";
                wire = Some Unauthorized;
              };
              {
                code = "bus.none-pending";
                docs =
                  "The peer declined and nothing went wrong: a `job:claim` \
                   found no pending job of the requested types. The one member \
                   a consumer parks on.";
                wire = Some None_pending;
              };
            ];
        };
      transport =
        {
          docs =
            "Transport-neutral failure vocabulary. Every transport maps its \
             native failures to one of these, so a routing layer matches on \
             the code without knowing the wire kind. Over HTTP the mapping is \
             by status: `status` is an exact status, `statusFrom` every status \
             at or above it.";
          unclassified = "error";
          codes =
            [
              Status
                {
                  code = "unauthorized";
                  docs =
                    "Authentication is required: the token is missing, \
                     expired, or refused. A refusal of `limitRefusals` refuses \
                     the token too (contract/TRANSPORT-CONTRACT.md § A refused \
                     credential), and is reported as this code with its own \
                     status.";
                  status = 401;
                  limit_refusals =
                    Some [ { status = 429; code = Refusal_rate } ];
                };
              Status
                {
                  code = "forbidden";
                  docs = "Authenticated, and lacking permission.";
                  status = 403;
                  limit_refusals = None;
                };
              Status
                {
                  code = "not-found";
                  docs = "The resource is missing.";
                  status = 404;
                  limit_refusals = None;
                };
              Status
                {
                  code = "conflict";
                  docs =
                    "A concurrent modification, a duplicate, or another \
                     conflict with current state.";
                  status = 409;
                  limit_refusals = None;
                };
              Status
                {
                  code = "bad-request";
                  docs = "The request is malformed.";
                  status = 400;
                  limit_refusals = None;
                };
              Status
                {
                  code = "unprocessable";
                  docs =
                    "The request is well formed and cannot be carried out as \
                     it stands: an `Idempotency-Key` used for two different \
                     requests. Sent again, it is refused again.";
                  status = 422;
                  limit_refusals = None;
                };
              Status
                {
                  code = "rate-limited";
                  docs =
                    "A limit refused it; the refusal's `Retry-After` says when \
                     to return.";
                  status = 429;
                  limit_refusals = None;
                };
              Status_from
                {
                  code = "unavailable";
                  docs =
                    "The gateway is unreachable, the network failed, or the \
                     server answered 5xx.";
                  status_from = 500;
                };
              No_status
                { code = "error"; docs = "A failure no other member names." };
            ];
        };
      job =
        {
          docs =
            "Why a job its client follows ended without a result. A failure \
             the queue will retry is not one of these: the job goes on, and \
             its follower is told of the setback and keeps following.";
          codes =
            [
              {
                code = "job.failed";
                docs =
                  "The job failed and will not be tried again: the failure its \
                   worker reported, the one the dispatcher's `job:conclude` \
                   carries, or the one the job states as the queue holds it, \
                   announced or asked for.";
              };
              {
                code = "job.cancelled";
                docs =
                  "The job was cancelled before it ended, as the dispatcher's \
                   `job:conclude` says, or the job as the queue holds it, \
                   announced or asked for.";
              };
              {
                code = "job.stalled";
                docs =
                  "The job ran and said nothing for longer than its follower \
                   allows. The follower has asked for that job to be \
                   cancelled.";
              };
            ];
        };
      session =
        {
          docs =
            "Why a session itself is unusable, or what its client keeps could \
             not be kept or written. Per-request failures stay with their \
             caller.";
          codes =
            [
              {
                code = "session.construct-failed";
                docs =
                  "A session for the knowledge base could not be built or made \
                   ready.";
              };
              {
                code = "session.auth-failed";
                docs =
                  "The stored credential could not be validated at startup, \
                   for a reason other than the gateway refusing it.";
              };
              {
                code = "session.refresh-exhausted";
                docs =
                  "The session could not be renewed: the issuer refused, or \
                   stayed unreachable until the retry budget was spent. Not a \
                   prompt to retry: retrying already happened.";
              };
              {
                code = "session.credential-refused";
                docs =
                  "The gateway refused a token the issuer had just issued. The \
                   two disagree about who may sign in, and renewing again \
                   cannot change the answer: the session is over, and signing \
                   in again is what is left.";
              };
              {
                code = "session.keep-failed";
                docs =
                  "The sign-in the session holds could not be read before its \
                   client saved what it keeps, or could not record the person \
                   the gateway named, so it is not known to name the person \
                   that is kept for: the client keeps nothing more for the \
                   rest of its life. The session itself goes on, and says so \
                   once on its errors stream.";
              };
              {
                code = "session.save-refused";
                docs =
                  "The storage refused a write of what the session's client \
                   keeps. The save stays owed: the client's next change, or \
                   its closing, writes it again, and what its closing cannot \
                   write is lost. The session says so on its errors stream \
                   once for each write the storage refuses, with what the \
                   storage said, a refusal of its closing among them, before \
                   the stream ends. The session itself goes on.";
              };
            ];
        };
      sign_in =
        {
          docs =
            "Why a person could not be signed in at the issuer a knowledge \
             base trusts, or a session could not be renewed there. Over the \
             authorization-code grant, the device grant, the refresh grant and \
             revocation alike.";
          codes =
            [
              {
                code = "no-issuer";
                docs =
                  "The knowledge base trusts no external issuer: there is \
                   nowhere to sign in.";
              };
              {
                code = "discovery";
                docs =
                  "The knowledge base did not say which issuer it trusts, or \
                   the issuer did not describe itself, or described another \
                   issuer, or offers no endpoint the grant needs.";
              };
              {
                code = "no-pending";
                docs =
                  "A sign-in response arrived and no sign-in is pending here: \
                   it was completed already, or begun somewhere else.";
              };
              {
                code = "state";
                docs =
                  "The sign-in response does not belong to the pending sign-in.";
              };
              {
                code = "denied";
                docs = "The person, or the issuer, refused the sign-in.";
              };
              {
                code = "expired";
                docs = "The device code ran out before it was approved.";
              };
              {
                code = "aborted";
                docs = "The sign-in was abandoned by whoever began it.";
              };
              {
                code = "exchange";
                docs =
                  "The issuer refused a token request, a device authorization \
                   or a revocation, or answered without what was asked for.";
              };
            ];
        };
      kb_identity =
        {
          docs =
            "Why a knowledge base that was reached with a fresh sign-in could \
             not be registered: it has to say who it is, and nothing stands in \
             for its answer.";
          codes =
            [
              {
                code = "unreachable";
                docs = "The knowledge base was not reached, so it said nothing.";
              };
              {
                code = "not-reported";
                docs =
                  "The knowledge base answered that it cannot say what it is.";
              };
            ];
        };
      span_refusal =
        {
          docs =
            "Why no annotation was built of a span: the span is not the \
             text's, or, for a PDF, is nowhere on its pages, or the PDF's \
             anchored text does not hold together. \
             definitions/tables/annotations/builder_cases.ml holds when each \
             is given.";
          codes =
            [
              {
                code = "span-out-of-range";
                docs =
                  "The span's offsets are not two whole numbers from 0, the \
                   second no less than the first, within the text.";
              };
              {
                code = "exact-mismatch";
                docs =
                  "The words the span states are not the text between its \
                   offsets.";
              };
              {
                code = "prefix-mismatch";
                docs =
                  "The prefix the span states is not the text just before it.";
              };
              {
                code = "suffix-mismatch";
                docs =
                  "The suffix the span states is not the text just after it.";
              };
              {
                code = "nothing-located";
                docs =
                  "No item of the PDF's anchored text holds any of the span, \
                   so it is nowhere on a page.";
              };
              {
                code = "exact-not-covered";
                docs =
                  "The items of the PDF's anchored text that hold the span do \
                   not have its words.";
              };
              {
                code = "item-out-of-range";
                docs =
                  "An item of the PDF's anchored text is no stretch of that \
                   text: its offsets are not two whole numbers from 0, the \
                   second no less than the first, within the text. This one is \
                   said of the anchored text and not of the span: the items \
                   are what say where the text is on a page, and no span is \
                   built on an anchored text one of whose items cannot be.";
              };
            ];
        };
      control =
        {
          docs =
            "Why a request of the launcher's control API (`xynolog control`, \
             contract/LAUNCHER-CONTROL.md) failed. The launcher sends one in \
             each error's data, and Desktop reads it. A knowledge base never \
             sends one.";
          codes =
            [
              {
                code = "control.invalid-params";
                docs =
                  "The request's params are not what its method's schema \
                   admits. The error's fields name each fault.";
                rpc = -32602;
                retryable = false;
              };
              {
                code = "control.unsupported-api-version";
                docs =
                  "The request is written to a version of the control API this \
                   launcher does not speak. The error's supported field names \
                   the ones it does.";
                rpc = -32602;
                retryable = false;
              };
              {
                code = "control.invalid-request";
                docs =
                  "The launcher refuses the request as the command line \
                   refuses the same options: they contradict each other, or do \
                   not apply to what they name.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.invalid-service";
                docs =
                  "The request names a service or a group the launcher has \
                   none of.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.invalid-value";
                docs =
                  "The launcher refuses a setting's value, as a start would \
                   refuse it. The previous value is kept.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.unknown-setting";
                docs = "The request names a setting the launcher does not keep.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.unknown-worker";
                docs =
                  "The request names a worker there is none of: on this \
                   machine, or, for identity.workers.revoke, among those the \
                   knowledge base lets in. Nothing was done.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.worker-name-taken";
                docs =
                  "The request would call a worker by a name another has: on \
                   this machine, in a knowledge base's documents, or at the \
                   knowledge base's issuer. Nothing was done.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.target-required";
                docs =
                  "Several stacks could be meant and the request names none of \
                   them. The error's choices name each; nothing was done.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.target-ambiguous";
                docs =
                  "The root the request names is the basename of several \
                   registered roots. The error's choices name each by its \
                   path; nothing was done.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.root-not-found";
                docs =
                  "The root the request names is not a knowledge base's clone: \
                   no such directory, no .xynolog/ in it, or a project file \
                   the launcher refuses.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.root-not-registered";
                docs = "The root the request names is not in the registry.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.stack-not-recorded";
                docs =
                  "The request needs a stack of its target recorded on this \
                   machine, and none is.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.stack-recorded";
                docs =
                  "The request would change what a recorded stack depends on: \
                   stop the stack first.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.start-in-progress";
                docs =
                  "Another xynolog start of the same knowledge base holds its \
                   start lock.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.runtime-unavailable";
                docs =
                  "No container runtime the request can use is on the \
                   launcher's PATH.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.runtime-not-running";
                docs =
                  "The container runtime the request needs is on the \
                   launcher's PATH, and refuses: its service or daemon is not \
                   running. Nothing was read or started. The message names the \
                   command that starts it, which runtime.start runs.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.runtime-not-answering";
                docs =
                  "The container runtime the request needs did not answer \
                   within the launcher's bound. Nothing was read or started.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.runtime-not-startable";
                docs =
                  "The launcher cannot start the runtime runtime.start names: \
                   another vendor's docker, or a daemon the system's service \
                   manager runs. Its message says how to start it.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.image-missing";
                docs =
                  "An image the stack's documents name as built on this \
                   machine is not here. Nothing was read or started. The \
                   message names each image missing and how to build it.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.dependency-unavailable";
                docs =
                  "A program the request needs besides a container runtime \
                   (gh, for a codespace) is not on the launcher's PATH.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.unreachable";
                docs =
                  "What the request needs to reach did not answer: the \
                   knowledge base, its issuer, or a codespace's forward.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.instance-in-use";
                docs =
                  "An instance of the name the run gives already runs on this \
                   machine for its target, whichever control server or command \
                   started it. Nothing was started.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.instance-not-found";
                docs =
                  "No run of an instance of the name the request gives is in \
                   flight on this machine for its target: none was started, or \
                   its run has been answered.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.confirmation-required";
                docs =
                  "The request would destroy something, and does not state \
                   that a person confirmed it.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.unreadable-state";
                docs =
                  "The launcher's own record of this machine (the stack \
                   record, the registry, the sign-in store) cannot be read. \
                   Nothing was assumed in its place.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.already-signed-in";
                docs =
                  "The launcher's stored session for the target is valid: \
                   there is nothing to sign in to.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.sign-in-failed";
                docs =
                  "The person was not signed in: the issuer refused or the \
                   code expired, the gateway refused the token, or the session \
                   could not be kept. Nothing was stored.";
                rpc = -32000;
                retryable = true;
              };
              {
                code = "control.cancelled";
                docs = "The client cancelled the request before it ended.";
                rpc = -32000;
                retryable = false;
              };
              {
                code = "control.failed";
                docs =
                  "The request failed for a reason no other code names. Its \
                   message says why, as the command line would.";
                rpc = -32000;
                retryable = true;
              };
            ];
        };
    }
