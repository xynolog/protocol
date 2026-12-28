open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_messages

let added = "/resources/{id}/representations"
let turn = "/conversations/{conversationId}/turns/{turnId}"
let run = "/conversations/{conversationId}/runs/{runId}"
let given = "/given-texts"

let unattributed =
  "Xynolog-Principal is required: the record attributes every resource to \
   someone"

let not_multipart = "The body is not multipart/form-data"
let unsupported_media = "Unsupported media type: {type}"

(* The operations that record a new resource, whose file is in the working tree
   already. *)
let making_a_resource =
  [ "yield:create"; "yield:clone-persist"; "yield:clone-create" ]

(* The operations whose command writes for the job it cites, when it cites
   one. *)
let citing_a_job = [ "yield:create"; "mark:commit"; "mark:create-request" ]

(* The operations whose command records an event of the resource it names. *)
let on_a_resource =
  [
    "mark:create-request";
    "mark:commit";
    "mark:delete";
    "mark:archive";
    "mark:unarchive";
    "mark:update-entity-types";
    "bind:update-body";
    "job:append";
  ]

(* The operations whose command names a file of the working tree. *)
let naming_a_file = making_a_resource @ [ "yield:update" ]

(* The refusal of a place no upload may name, for the file [whose] says. *)
let place_invalid prefix route whose =
  {
    name = prefix ^ "-place-invalid";
    method_ = Post;
    route;
    status = 400;
    code = None;
    situation =
      whose
      ^ " `storageUri` that names no place an upload may: `{refusal}` is the \
         refusal's message, as `refusals` states it for `storage-uri-scheme`, \
         `storage-uri-outside` or `storage-uri-hidden`.";
    error = "{refusal}";
  }

(* The refusal of a place another file has, by the upload that makes a resource,
   for any of its files, and by the route that adds one. *)
let place_taken prefix route whose ~among =
  {
    name = prefix ^ "-place-taken";
    method_ = Post;
    route;
    status = 409;
    code = None;
    situation =
      whose
      ^ " `storageUri` where another file is, by whatever name of the place: \
         the storage-uri index has an entry for it, or the working tree has \
         something there that is neither a file of these bytes nor an empty \
         one, or a file or a link to nothing where one of its directories \
         would be." ^ among ^ " `{uri}` is the URI.";
    error = "Another file is at this storage URI: {uri}";
  }

(* The refusal of a file that has an anchored text's media type and is none, for
   [whose] file. *)
let anchored_text_type ?(method_ = Post) prefix route whose =
  {
    name = prefix ^ "-anchored-text-type";
    method_;
    route;
    status = 400;
    code = None;
    situation =
      whose
      ^ " file whose `format` is the media type of an anchored text, and which \
         is not added as one: `{type}` is the media type.";
    error = "This media type is an anchored text's: {type}";
  }

(* The same of an empty file, which whoever is refused may want to take away. *)
let place_empty prefix route whose =
  {
    name = prefix ^ "-place-empty";
    method_ = Post;
    route;
    status = 409;
    code = None;
    situation =
      whose
      ^ " `storageUri` where an empty file is that no resource holds, and the \
         bytes sent are not empty. `{uri}` is the URI.";
    error = "An empty file is at this storage URI: {uri}";
  }

(* What a read of a stream by position answers with instead, by the kind of
   the stream and its route, whose parameter [id] says which one. *)
let read_errors kind route ?id () =
  [
    {
      name = kind ^ "-events-bad-request";
      method_ = Get;
      route;
      status = 400;
      code = None;
      situation =
        ("A `fromSequence` that is not an integer of at least 1 in decimal \
          digits"
        ^ match id with Some _ -> ", or an id that is not one." | None -> ".");
      error =
        (match id with
        | Some id ->
            id ^ " path segment and integer fromSequence >= 1 are required"
        | None -> "integer fromSequence >= 1 is required");
    };
    {
      name = kind ^ "-events-read-failed";
      method_ = Get;
      route;
      status = 500;
      code = None;
      situation = "A read of the stream that failed.";
      error = "event read failed";
    };
  ]

let v =
  Author.table "archivist" "messages" ~stamp
    {
      comment =
        "The words of the Archivist's own refusals and of the messages it logs \
         that a reader of its output relies on (ARCHIVIST.md), word for word. \
         A text's `{name}` is filled as the row's `situation` says, and \
         nothing else in it varies. `boot` is each refusal to start of the \
         Archivist's own, beside the document and account refusals of \
         definitions/tables/service_environment/boot_refusals.ml: written in \
         that table's `line`, once, to stderr, before it exits with that \
         table's `exitCode`; unlike those, these name what the Archivist was \
         pointed at, the gateway and the working tree. `unsent` is the failure \
         a reply that cannot be sent is answered with instead, on the \
         operation's failure channel. `refusals` is each refusal of an \
         operation, the `message` of its failure, and its `code` where it \
         carries one; `{channel}` is the operation's request channel. \
         `unauthorized` is the refusal of every route of the HTTP surface but \
         `/health`. `http` is each other error a route answers with: its \
         status and the body's `error`, and its `code` where the body carries \
         one. `logged` is each message the Archivist logs, at its `level`, \
         with the fields named in `fields`, each of the form given.";
      boot =
        [
          {
            name = "no-project-file";
            situation =
              "The working tree commits no `.xynolog/config.yaml`, so it \
               declares no `site.domain` (step 3).";
            refusal =
              "The knowledge base commits no .xynolog/config.yaml, so declares \
               no site.domain: it is the identity this knowledge base acts \
               under, and the audience it accepts tokens for";
          };
          {
            name = "misplaced-events";
            situation =
              "The tree holds an event file, one named as `eventFile` in \
               definitions/tables/archivist/layout.ml says, somewhere under \
               `.xynolog/` where no stream is (step 3): `{root}` is the \
               document's `root`, and `{file}` the file's path from it, \
               `/`-separated. Of several, any one is named.";
            refusal =
              "The knowledge base at {root} holds events where no log is kept, \
               in {file}. Nothing was changed. Move that log to its place, or \
               delete it, and start again.";
          };
          {
            name = "not-a-checkout";
            situation =
              "The project file says `git.sync` is true, and git cannot be run \
               in the root or says it is not inside a work tree (step 6): \
               `{root}` is the document's `root`, and `{why}` git's or the \
               system's reason, which varies.";
            refusal =
              "The knowledge base's project file says git.sync is true, and \
               {root} is not a git checkout ({why}). Make it one (git init), \
               or set git.sync to false.";
          };
          {
            name = "gateway-silent";
            situation =
              "The gateway does not answer its protected-resource metadata \
               (step 5): `{gateway}` is the document's `gatewayUrl`, and \
               `{reason}` why, which varies.";
            refusal =
              "The gateway at {gateway} did not say which knowledge base it \
               serves (/.well-known/oauth-protected-resource): {reason}";
          };
          {
            name = "gateway-elsewhere";
            situation =
              "The gateway serves another knowledge base than the tree (step \
               5): `{gateway}` is the document's `gatewayUrl`, `{served}` the \
               `resource` its metadata names, `{root}` the document's `root`, \
               `{tree}` the tree's audience (`https://<domain>`, each `:` \
               written `/`), and `{did}` the tree's DID.";
            refusal =
              "The gateway at {gateway} serves {served}, and the tree at \
               {root} is {tree} ({did})";
          };
        ];
      unsent =
        [
          {
            name = "too-large";
            situation =
              "A reply whose JSON is larger than a bus message may be: \
               `{bytes}` is its size in bytes, and `{maxBodyBytes}` `POST \
               /bus/emit`'s `x-xynolog-limits.maxBodyBytes` in the gateway's \
               API.";
            message =
              "The answer could not be sent: it is {bytes} bytes, and a bus \
               message may be {maxBodyBytes}";
          };
          {
            name = "not-sent";
            situation =
              "Any other reply that cannot be sent, once the transport gives \
               up, but a `mark:commit-ok`, which is logged and not answered \
               (ARCHIVIST.md § Commands): `{why}` is why, which varies.";
            message = "The answer could not be sent: {why}";
          };
        ];
      refusals =
        [
          {
            name = "job-half-cited";
            operations = citing_a_job;
            code = None;
            situation =
              "A command that has one of `jobId` and `attempt` and not the \
               other.";
            message =
              "{channel} refused: a write for a job names both `jobId` and \
               `attempt`";
          };
          {
            name = "unassigned-job";
            operations = citing_a_job;
            code = None;
            situation =
              "A command citing a job that the log of the resource it is \
               checked against holds no `job:assigned` of, and that did not \
               make the resource: `{jobId}` is the cited job, and \
               `{resourceId}` that resource.";
            message =
              "{channel} refused: cites job {jobId}, but the log of \
               {resourceId} holds no assignment of it, and the job did not \
               make it";
          };
          {
            name = "not-the-holder";
            operations = citing_a_job;
            code = None;
            situation =
              "A command citing a job that its sender was not the last to \
               take: `{jobId}` is the cited job, `{holder}` the `holder` of \
               its last `job:assigned`, and `{writer}` the command's sender.";
            message =
              "{channel} refused: job {jobId}'s recorded holder is {holder}, \
               not the writer {writer}";
          };
          {
            name = "attempt-not-open";
            operations = citing_a_job;
            code = None;
            situation =
              "A command citing an attempt of its sender's that is not the \
               job's last, or is over: `{attempt}` is the attempt, and \
               `{jobId}` the cited job.";
            message =
              "{channel} refused: attempt {attempt} of job {jobId} is not open";
          };
          {
            name = "job-not-for-this";
            operations = citing_a_job;
            code = None;
            situation =
              "A command that writes what the cited job is not for \
               (ARCHIVIST.md § What a job is for): `{jobId}` is the cited job, \
               and `{resourceId}` the resource the command writes on, or, for \
               `yield:create`, names in `generatedFrom`.";
            message =
              "{channel} refused: job {jobId} does not ask for this of \
               {resourceId}";
          };
          {
            name = "job-made-another";
            operations = [ "yield:create" ];
            code = None;
            situation =
              "A command citing a job that has made its resource, and that \
               would record another than the one there: `{jobId}` is the cited \
               job, and `{resourceId}` the resource it made.";
            message =
              "{channel} refused: job {jobId} has made {resourceId}, from \
               other fields or other content";
          };
          {
            name = "annotation-elsewhere";
            operations = [ "mark:commit"; "mark:create-request" ];
            code = None;
            situation =
              "An annotation whose target is not the resource the command \
               names: `{source}` is the target's, and `{resourceId}` the \
               command's.";
            message =
              "{channel} refused: an annotation is recorded on the resource it \
               targets, {source}, and not on {resourceId}";
          };
          {
            name = "sourceless-create";
            operations = [ "yield:create" ];
            code = None;
            situation =
              "A `yield:create` that cites a job and names no \
               `generatedFrom.resourceId`.";
            message =
              "yield:create refused: a create citing a job must name the \
               source resource its job was assigned on \
               (generatedFrom.resourceId)";
          };
          {
            name = "annotation-with-provenance";
            operations = [ "mark:commit" ];
            code = None;
            situation =
              "An annotation that arrives with a member the knowledge base \
               sets: `{member}` is the first it has of "
              ^ String.concat ", "
                  (List.map
                     (fun member -> "`" ^ member ^ "`")
                     Definitions_schemas.Annotation.set_by_the_knowledge_base)
              ^ ", in that order, and `{annotationId}` is its `id`. What it \
                 was made with is said beside it, in the command's own \
                 `instrument`.";
            message =
              "{channel} refused: `{member}` on annotation {annotationId} is \
               set by the knowledge base, never sent on an annotation";
          };
          {
            name = "not-annotatable";
            operations = [ "mark:create-request" ];
            code = None;
            situation =
              "A target whose resource's content cannot be annotated: \
               `{mediaType}` is its media type.";
            message = "\"{mediaType}\" cannot be annotated";
          };
          {
            name = "update-not-the-display";
            operations = [ "yield:update" ];
            code = None;
            situation =
              "New content at a place the resource's display is not at, or for \
               a resource the record holds no display of: `{uri}` is the URI.";
            message = "The resource's display is not at this storage URI: {uri}";
          };
          {
            name = "storage-uri-scheme";
            operations = naming_a_file;
            code = None;
            situation =
              "A storage URI that does not begin `file://`: `{uri}` is the URI.";
            message = "Invalid storage URI (must start with file://): {uri}";
          };
          {
            name = "storage-uri-outside";
            operations = naming_a_file;
            code = None;
            situation =
              "A storage URI that begins `file://` and either names the \
               working tree's root or has a `..` part: `{uri}` is the URI.";
            message =
              "Invalid storage URI (must name a file inside the working tree): \
               {uri}";
          };
          {
            name = "storage-uri-hidden";
            operations = naming_a_file;
            code = None;
            situation =
              "A storage URI that is neither `storage-uri-scheme`'s nor \
               `storage-uri-outside`'s and has a part that begins `.`, what \
               prints nothing passed over, and is not `.` alone: the event \
               log, the project file and git's own files are in such places. \
               `{uri}` is the URI.";
            message =
              "Invalid storage URI (must not name a hidden file or directory): \
               {uri}";
          };
          {
            name = "storage-uri-taken";
            operations = making_a_resource;
            code = None;
            situation =
              "A new resource at a place a resource holds, by whatever name of \
               the place, though that resource be archived or its file be \
               gone: `{uri}` is the URI the command names.";
            message = "Another resource is at this storage URI: {uri}";
          };
          {
            name = "checksum-mismatch";
            operations = naming_a_file;
            code = None;
            situation =
              "Content registered whose file is not the checksum expected: \
               `{uri}` is the URI, `{expected}` the first 8 characters of the \
               checksum expected, and `{actual}` the first 8 of the file's.";
            message =
              "Checksum mismatch for {uri}: expected {expected}... but got \
               {actual}...\n\
               The file on disk differs from the recorded checksum. Has it \
               been modified since staging?";
          };
          {
            name = "entity-type-not-registered";
            operations = [ "mark:update-entity-types" ];
            code = None;
            situation =
              "Types to add that are not in the vocabulary: `{types}` is each \
               that is not, in the order the command names them, joined by `, \
               `.";
            message = "Entity type not registered: {types}";
          };
          {
            name = "resource-not-found";
            operations =
              [ "browse:resource-requested"; "browse:events-requested" ]
              @ on_a_resource @ [ "yield:create" ];
            code = Some Not_found;
            situation =
              "A resource with no events; for `mark:create-request`, also one \
               whose view holds no display, so names no media type to \
               annotate; and for `yield:create`, one whose annotation \
               `generatedFrom` names, which the new resource would be linked \
               from.";
            message = "Resource not found";
          };
          {
            name = "annotated-resource-not-found";
            operations =
              [
                "browse:annotation-requested";
                "browse:annotation-history-requested";
              ];
            code = Some Not_found;
            situation =
              "An annotation asked for on a resource the Archivist holds no \
               view of: `{resourceId}` is the resource's id.";
            message = "Resource {resourceId} not found in view storage";
          };
          {
            name = "annotation-not-found";
            operations =
              [
                "browse:annotation-requested";
                "browse:annotation-history-requested";
              ];
            code = Some Not_found;
            situation = "An annotation the resource's view does not hold.";
            message = "Annotation not found";
          };
          {
            name = "path-escapes";
            operations = [ "browse:directory-requested" ];
            code = None;
            situation = "A path outside the working tree.";
            message = "path escapes project root";
          };
          {
            name = "path-not-found";
            operations = [ "browse:directory-requested" ];
            code = None;
            situation = "A path of the working tree that is not there.";
            message = "path not found";
          };
          {
            name = "clone-source-not-found";
            operations = [ "yield:clone-token-requested" ];
            code = None;
            situation = "A token asked for a resource with no view.";
            message = "Resource not found";
          };
          {
            name = "clone-content-not-found";
            operations = [ "yield:clone-token-requested" ];
            code = None;
            situation =
              "A token asked for a resource whose content is not in the \
               working tree.";
            message = "Resource content not found";
          };
          {
            name = "invalid-token";
            operations =
              [ "yield:clone-resource-requested"; "yield:clone-create" ];
            code = None;
            situation =
              "A token the Archivist did not issue, or has forgotten or spent.";
            message = "Invalid or expired token";
          };
          {
            name = "token-expired";
            operations =
              [ "yield:clone-resource-requested"; "yield:clone-create" ];
            code = None;
            situation = "A token issued more than fifteen minutes before.";
            message = "Token expired";
          };
          {
            name = "token-source-not-found";
            operations =
              [ "yield:clone-resource-requested"; "yield:clone-create" ];
            code = None;
            situation = "A token whose resource is no longer held.";
            message = "Source resource not found";
          };
          {
            name = "conversation-not-found";
            operations =
              [
                "mark:name-conversation";
                "conversation:start-run";
                "conversation:call-tools";
                "conversation:return-tool";
                "conversation:end-run";
              ];
            code = Some Not_found;
            situation =
              "A conversation that has no turn: only a turn begins one.";
            message = "Conversation not found";
          };
          {
            name = "run-not-found";
            operations =
              [
                "yield:add-turn";
                "conversation:call-tools";
                "conversation:return-tool";
                "conversation:end-run";
              ];
            code = Some Not_found;
            situation =
              "A run the conversation does not have: `{runId}` is the run.";
            message = "Run {runId} is not in the conversation";
          };
          {
            name = "turn-not-found";
            operations = [ "yield:add-turn"; "conversation:start-run" ];
            code = Some Not_found;
            situation =
              "A turn to come after, to answer or to show from that the \
               conversation does not have: `{turnId}` is the turn. A \
               conversation that has no turn yet has none to come after.";
            message = "Turn {turnId} is not in the conversation";
          };
          {
            name = "message-not-found";
            operations = [ "yield:add-turn" ];
            code = Some Not_found;
            situation = "A turn whose message is a resource with no view.";
            message = "Resource not found";
          };
          {
            name = "id-taken";
            operations =
              [
                "yield:add-turn";
                "conversation:start-run";
                "conversation:call-tools";
                "conversation:return-tool";
              ];
            code = None;
            situation =
              "An id the conversation has for something else, or for what \
               another principal sent: `{kind}` is `turn`, `run` or `call`, \
               and `{id}` the id. For `conversation:return-tool` it is a call \
               that has another result. For `conversation:call-tools` it is \
               the first call, in the command's order, whose id its run has, \
               where the command is not the very one recorded; or whose id the \
               command has twice.";
            message = "Another {kind} is recorded under this id: {id}";
          };
          {
            name = "run-over";
            operations =
              [
                "yield:add-turn";
                "conversation:call-tools";
                "conversation:return-tool";
                "conversation:end-run";
              ];
            code = None;
            situation =
              "A run that is over, by its turn or by its end, and whose ending \
               is not this command: `{runId}` is the run.";
            message = "Run {runId} is over";
          };
          {
            name = "answer-elsewhere";
            operations = [ "yield:add-turn" ];
            code = None;
            situation =
              "A turn made by a run that does not come after the turn the run \
               answers, next or further on: `{turnId}` is the turn the run \
               answers, and `{runId}` the run.";
            message =
              "The turn does not come after turn {turnId}, which run {runId} \
               answers";
          };
          {
            name = "shown-elsewhere";
            operations = [ "conversation:start-run" ];
            code = None;
            situation =
              "A turn to show from that is not the turn the run answers, nor \
               on the way back from it: `{turnId}` is the turn to show from, \
               and `{answersTurnId}` the one the run answers.";
            message =
              "Turn {turnId} is not on the way back from turn {answersTurnId}";
          };
          {
            name = "not-a-given-text";
            operations = [ "conversation:start-run" ];
            code = None;
            situation =
              "A text the model is given by a resource that is not there, or \
               was made as neither instructions nor tool definitions: \
               `{resourceId}` is the resource.";
            message = "Resource {resourceId} holds no text given to a model";
          };
          {
            name = "call-not-found";
            operations = [ "conversation:return-tool" ];
            code = Some Not_found;
            situation =
              "A result of a call the run did not make: `{callId}` is the \
               call, and `{runId}` the run.";
            message = "Run {runId} made no call {callId}";
          };
          {
            name = "content-fixed";
            operations = [ "yield:update" ];
            code = None;
            situation =
              "New content for a resource made for a conversation: \
               `{resourceId}` is the resource, and `{madeAs}` what it was made \
               as.";
            message =
              "The content of resource {resourceId} does not change: it was \
               made as {madeAs}";
          };
        ];
      unauthorized =
        {
          status = 401;
          error = "unauthorized";
          presented = "Bearer error=\"invalid_token\"";
          absent = "Bearer";
        };
      http =
        [
          {
            name = "stream-listing-failed";
            method_ = Get;
            route = "/events";
            status = 500;
            code = None;
            situation = "A listing of the log's streams that failed.";
            error = "stream listing failed";
          };
        ]
        @ read_errors "resource" "/events/resources/{resourceId}"
            ~id:"resourceId" ()
        @ read_errors "vocabulary" "/events/vocabulary" ()
        @ read_errors "principal" "/events/principals/{principalDid}"
            ~id:"principalDid" ()
        @ read_errors "conversation" "/events/conversations/{conversationId}"
            ~id:"conversationId" ()
        @ [
            {
              name = "content-read-failed";
              method_ = Get;
              route = "/resources/{id}/content";
              status = 500;
              code = None;
              situation = "A file missing from the working tree.";
              error = "content read failed";
            };
            {
              name = "content-no-resource";
              method_ = Get;
              route = "/resources/{id}/content";
              status = 404;
              code = Some "resource";
              situation = "No view of the resource: `{id}` is the path's id.";
              error = "Resource not found: {id}";
            };
            {
              name = "content-no-representation";
              method_ = Get;
              route = "/resources/{id}/content";
              status = 404;
              code = Some "representation";
              situation =
                "A view with no display, or one with no storage URI: `{id}` is \
                 the path's id.";
              error =
                "Resource representation not found: no storageUri for {id}";
            };
            {
              name = "content-no-checksum";
              method_ = Get;
              route = "/resources/{id}/content";
              status = 404;
              code = Some "representation";
              situation =
                "A `checksum` that none of the resource's representations has: \
                 `{id}` is the path's id, and `{checksum}` the checksum as it \
                 was asked.";
              error =
                "Resource representation not found: {id} holds none with \
                 checksum {checksum}";
            };
            {
              name = "content-text-not-yet";
              method_ = Get;
              route = "/resources/{id}/content";
              status = 406;
              code = Some "not-yet";
              situation =
                "A read with no `checksum` whose `Accept` allows an anchored \
                 text and nothing the resource has, where the text of its \
                 display's type is derived and none has been read from its \
                 present bytes: `{id}` is the path's id.";
              error =
                "Not acceptable: no anchored text of {id} has been read from \
                 its present content";
            };
            {
              name = "content-no-such-type";
              method_ = Get;
              route = "/resources/{id}/content";
              status = 406;
              code = Some "no-such-type";
              situation =
                "Any other read with no `checksum` whose `Accept` allows \
                 nothing the resource has: `{id}` is the path's id.";
              error =
                "Not acceptable: {id} holds no representation of a media type \
                 that Accept allows";
            };
            {
              name = "content-range-not-satisfiable";
              method_ = Get;
              route = "/resources/{id}/content";
              status = 416;
              code = None;
              situation =
                "A `Range` that is answered 416 by contract/TRANSPORT-HTTP.md \
                 § A range of a resource's bytes: `{length}` is how many bytes \
                 the representation holds.";
              error =
                "Range not satisfiable: the representation holds {length} bytes";
            };
            {
              name = "jsonld-not-found";
              method_ = Get;
              route = "/resources/{id}/jsonld";
              status = 404;
              code = None;
              situation = "A resource with no events.";
              error = "Resource not found";
            };
            {
              name = "annotations-not-found";
              method_ = Get;
              route = "/resources/{id}/annotations";
              status = 404;
              code = None;
              situation = "No view of the resource, or an id that is not one.";
              error = "Resource not found";
            };
            {
              name = "upload-unattributed";
              method_ = Post;
              route = "/resources";
              status = 400;
              code = None;
              situation = "An upload without `Xynolog-Principal`.";
              error = unattributed;
            };
            {
              name = "upload-not-multipart";
              method_ = Post;
              route = "/resources";
              status = 400;
              code = None;
              situation = "A body that is not `multipart/form-data`.";
              error = not_multipart;
            };
            {
              name = "upload-unsupported-media";
              method_ = Post;
              route = "/resources";
              status = 400;
              code = None;
              situation =
                "A `format`, the display's or a further file's, whose media \
                 type is not one Xynolog knows: `{type}` is the media type.";
              error = unsupported_media;
            };
            {
              name = "upload-key-reused";
              method_ = Post;
              route = "/resources";
              status = 422;
              code = None;
              situation =
                "An `Idempotency-Key` whose resource was recorded from other \
                 fields or other bytes of the display, a copy's key sent with \
                 no clone token, or a new resource's sent with one.";
              error =
                "This Idempotency-Key names a resource recorded from other \
                 fields or other bytes";
            };
            {
              name = "upload-source-not-found";
              method_ = Post;
              route = "/resources";
              status = 404;
              code = None;
              situation =
                "An upload that names an annotation it was made for, on a \
                 resource with no events.";
              error = "Resource not found";
            };
            {
              name = "upload-job-not-held";
              method_ = Post;
              route = "/resources";
              status = 412;
              code = None;
              situation =
                "An upload for a job in an attempt that its sender does not \
                 hold or that is over: `{refusal}` is the refusal's message, \
                 as `refusals` states it of `yield:create` for \
                 `unassigned-job`, `not-the-holder` or `attempt-not-open`.";
              error = "{refusal}";
            };
            {
              name = "upload-job-not-for-this";
              method_ = Post;
              route = "/resources";
              status = 400;
              code = None;
              situation =
                "An upload that cites a job by one of `jobId` and `attempt`, \
                 cites one and names no resource it was made from, or is not \
                 what the job is for: `{refusal}` is the refusal's message, as \
                 `refusals` states it of `yield:create` for `job-half-cited`, \
                 `sourceless-create` or `job-not-for-this`.";
              error = "{refusal}";
            };
            {
              name = "upload-job-made-another";
              method_ = Post;
              route = "/resources";
              status = 422;
              code = None;
              situation =
                "An upload for a job that has made its resource, from other \
                 fields or other bytes of the display: `{refusal}` is the \
                 refusal's message, as `refusals` states it of `yield:create` \
                 for `job-made-another`.";
              error = "{refusal}";
            };
            {
              name = "upload-refused";
              method_ = Post;
              route = "/resources";
              status = 500;
              code = None;
              situation =
                "Bytes that could not be stored, the display's or a further \
                 file's, or a record that could not be written or is refused, \
                 a further file's or a link's among them: `{refusal}` says \
                 why. For a file that could not be stored it has the file's \
                 `storageUri`, and for a refused copy it is as `refusals` \
                 states it for `yield:clone-create`.";
              error = "{refusal}";
            };
            {
              name = "representation-unattributed";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation = "A file added without `Xynolog-Principal`.";
              error = unattributed;
            };
            {
              name = "representation-not-multipart";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation = "A body that is not `multipart/form-data`.";
              error = not_multipart;
            };
            {
              name = "representation-unsupported-media";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation =
                "A `format` whose media type is not one Xynolog knows: \
                 `{type}` is the media type.";
              error = unsupported_media;
            };
            {
              name = "representation-not-an-anchored-text";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation =
                "An anchored text whose bytes do not unpack, as \
                 definitions/tables/text/unpack_cases.ml says: `{why}` is why, \
                 which varies.";
              error = "The file is not an anchored text: {why}";
            };
            {
              name = "representation-text-half-cited";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation =
                "An anchored text whose upload has one of `jobId` and \
                 `attempt` and not the other.";
              error = "A text for a job names both `jobId` and `attempt`";
            };
            {
              name = "representation-text-unassigned";
              method_ = Post;
              route = added;
              status = 412;
              code = None;
              situation =
                "An anchored text citing a job that the resource's log holds \
                 no `job:assigned` of, and that did not make the resource: \
                 `{jobId}` is the cited job, and `{resourceId}` the resource.";
              error =
                "The log of {resourceId} holds no assignment of job {jobId}, \
                 and the job did not make it";
            };
            {
              name = "representation-text-not-the-holder";
              method_ = Post;
              route = added;
              status = 412;
              code = None;
              situation =
                "An anchored text citing a job that its sender was not the \
                 last to take: `{jobId}` is the cited job, `{holder}` the \
                 `holder` of its last `job:assigned`, and `{writer}` the \
                 upload's sender.";
              error = "Job {jobId}'s recorded holder is {holder}, not {writer}";
            };
            {
              name = "representation-text-attempt-not-open";
              method_ = Post;
              route = added;
              status = 412;
              code = None;
              situation =
                "An anchored text citing an attempt of its sender's that is \
                 not the job's last, or is over: `{attempt}` is the attempt, \
                 and `{jobId}` the cited job.";
              error = "Attempt {attempt} of job {jobId} is not open";
            };
            {
              name = "representation-text-of-another-job";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation =
                "An anchored text citing a job that is not for the text of \
                 this resource (ARCHIVIST.md § What a job is for): `{jobId}` \
                 is the cited job, and `{resourceId}` the resource.";
              error = "Job {jobId} does not ask for the text of {resourceId}";
            };
            {
              name = "representation-text-not-derived";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation =
                "An anchored text for a resource whose display has none: \
                 `{type}` is the display's media type, or `no display`.";
              error = "This resource's text is not derived: {type}";
            };
            {
              name = "representation-text-of-other-content";
              method_ = Post;
              route = added;
              status = 400;
              code = None;
              situation =
                "An anchored text whose `contentChecksum` is that of no \
                 content the resource's log has given its display.";
              error = "This text was read from content the resource never had";
            };
            {
              name = "representation-text-replaced";
              method_ = Post;
              route = added;
              status = 409;
              code = None;
              situation =
                "An anchored text whose `replaces` is not the checksum of the \
                 one its content has, or that has none where its content has \
                 one: `{checksum}` is the checksum of the one that content \
                 has, or `none`.";
              error = "This content has another anchored text: {checksum}";
            };
            {
              name = "representation-no-resource";
              method_ = Post;
              route = added;
              status = 404;
              code = None;
              situation = "No view of the resource, or an id that is not one.";
              error = "Resource not found";
            };
            {
              name = "representation-refused";
              method_ = Post;
              route = added;
              status = 500;
              code = None;
              situation =
                "Bytes that could not be stored, or a record that is refused: \
                 `{refusal}` says why, and has the `storageUri` of a file that \
                 could not be stored.";
              error = "{refusal}";
            };
            {
              name = "message-unattributed";
              method_ = Put;
              route = turn;
              status = 400;
              code = None;
              situation = "A message without `Xynolog-Principal`.";
              error = unattributed;
            };
            {
              name = "message-not-an-id";
              method_ = Put;
              route = turn;
              status = 400;
              code = None;
              situation =
                "An id of the path that is not one: `{name}` is the path's \
                 parameter, `conversationId` or `turnId`.";
              error = "{name} is not an id";
            };
            {
              name = "message-not-multipart";
              method_ = Put;
              route = turn;
              status = 400;
              code = None;
              situation = "A body that is not `multipart/form-data`.";
              error = not_multipart;
            };
            {
              name = "message-unsupported-media";
              method_ = Put;
              route = turn;
              status = 400;
              code = None;
              situation =
                "A `format` whose media type is not one Xynolog knows: \
                 `{type}` is the media type.";
              error = unsupported_media;
            };
            {
              name = "message-misplaced";
              method_ = Put;
              route = turn;
              status = 409;
              code = None;
              situation =
                "A turn the conversation cannot take: `{refusal}` is as \
                 `refusals` states it for `yield:add-turn`, where that is \
                 `turn-not-found`, `run-not-found`, `run-over` or \
                 `answer-elsewhere`.";
              error = "{refusal}";
            };
            {
              name = "message-another";
              method_ = Put;
              route = turn;
              status = 422;
              code = None;
              situation =
                "A turn the conversation has, sent by another principal, with \
                 other fields or with other bytes: `{turnId}` is the turn. \
                 What was sent with the same two ids and recorded without its \
                 turn is held to the same.";
              error = "Another turn is recorded under this id: {turnId}";
            };
            {
              name = "message-refused";
              method_ = Put;
              route = turn;
              status = 500;
              code = None;
              situation =
                "Bytes that could not be stored, or a record that is refused: \
                 `{refusal}` says why.";
              error = "{refusal}";
            };
            {
              name = "given-unattributed";
              method_ = Post;
              route = given;
              status = 400;
              code = None;
              situation = "A text without `Xynolog-Principal`.";
              error = unattributed;
            };
            {
              name = "given-not-multipart";
              method_ = Post;
              route = given;
              status = 400;
              code = None;
              situation = "A body that is not `multipart/form-data`.";
              error = not_multipart;
            };
            {
              name = "given-no-text";
              method_ = Post;
              route = given;
              status = 400;
              code = None;
              situation = "A text that is empty or not UTF-8.";
              error = "The text is empty, or is not UTF-8";
            };
            {
              name = "given-not-json";
              method_ = Post;
              route = given;
              status = 400;
              code = None;
              situation = "Tool definitions that are not JSON.";
              error = "The tool definitions are not JSON";
            };
            {
              name = "given-made-otherwise";
              method_ = Post;
              route = given;
              status = 422;
              code = None;
              situation =
                "A text the record holds as the other kind: `{madeAs}` is what \
                 it was made as.";
              error = "This text is recorded as another kind: {madeAs}";
            };
            {
              name = "given-refused";
              method_ = Post;
              route = given;
              status = 500;
              code = None;
              situation =
                "A text that could not be stored, or a record that is refused: \
                 `{refusal}` says why.";
              error = "{refusal}";
            };
            {
              name = "conversation-read-not-found";
              method_ = Get;
              route = "/conversations/{conversationId}";
              status = 404;
              code = None;
              situation =
                "A conversation that has no turn, or an id that is not one.";
              error = "Conversation not found";
            };
            {
              name = "run-read-no-conversation";
              method_ = Get;
              route = run;
              status = 404;
              code = None;
              situation =
                "A conversation that has no turn, or an id that is not one.";
              error = "Conversation not found";
            };
            {
              name = "run-read-not-found";
              method_ = Get;
              route = run;
              status = 404;
              code = None;
              situation =
                "A run the conversation does not have, or an id that is not \
                 one.";
              error = "Run not found";
            };
            anchored_text_type "upload" "/resources"
              "The display, or a further,";
            place_invalid "upload" "/resources"
              "The display's, or a `representation` part's,";
            place_taken "upload" "/resources"
              "The display's, or a `representation` part's,"
              ~among:
                " Another file of the same upload that is to be there, inside \
                 it or around it, is such a file too.";
            place_empty "upload" "/resources"
              "The display's, or a `representation` part's,";
            anchored_text_type "representation" added "A";
            anchored_text_type ~method_:Put "message" turn "A message's";
            place_invalid "representation" added "A";
            place_taken "representation" added "A" ~among:"";
            place_empty "representation" added "A";
          ];
      logged =
        [
          {
            name = "not-an-event";
            level = Warn;
            situation =
              "A line of the log that is not an event, found when the views \
               are rebuilt: `{path}` is its event file's path, and `{line}` \
               its line number, counted from 1.";
            message = "The event log holds something that is not an event";
            fields = [ ("what", "{path} line {line} is not an event") ];
          };
          {
            name = "directory-not-flushed";
            level = Warn;
            situation =
              "The first directory in the life of the process that the storage \
               under it cannot flush, as the system says with `EINVAL`: \
               `{directory}` is its path. The Archivist flushes the root when \
               it starts, so each start on such storage logs this.";
            message =
              "This storage cannot flush a directory: a power cut may take \
               files made shortly before it, new resources and their history \
               among them";
            fields = [ ("directory", "{directory}") ];
          };
        ];
    }
