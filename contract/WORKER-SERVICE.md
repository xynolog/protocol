# Worker Service

What the Worker service does: the process a worker image runs. It is a worker
in the sense of [WORKER-CONTRACT.md](./WORKER-CONTRACT.md), and keeps that
contract; this document is everything else it does. How it is configured and
what it refuses to start on, the agent it is at each knowledge base it serves
and the engines it runs there, what one knowledge base's trouble stops, what it
reads for a job, what it asks its model and what it does with the answer, how
it gives a resource its text, what it commits and reports, how it ends a job,
and how it stops. What the dispatcher does with a worker's messages is
[JOBS.md](./JOBS.md), and what the record does with them is
[ARCHIVIST.md](./ARCHIVIST.md).

A Worker service written in another language does what is written here. If
the code deviates from it, the code is wrong, or this document is wrong and is
corrected deliberately. There is no third option.

**How this document is held.** Each rule ends with *Held by* and the case of
the worker-service conformance suite
([`conformance/ocaml/worker_service`](../conformance/ocaml/worker_service/README.md))
that fails when a Worker service breaks it: `worker-service/<case>` is the
file `<case>.ml` there. The suite starts the service as a process and
meets it only at its boundary, so the same cases judge every implementation. A
rule marked "Held by no case" is one nothing checks. The suite plays Ollama and
Anthropic, and **none of the other providers**: what is said below of a Google,
an OpenAI or a Together engine is held only by
[`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml),
every case of which an implementation's own tests run, failing on one they do
not know. Those of the Rust drivers are
`images/packages/rust/inference-drivers/tests/driver_cases/main.rs`.

**What it logs.** Where a rule says a line is logged by a name, such as
`claim-declined`, the line is the row of that name under `logged` in
[`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml):
its level, its words and the facts beside them.

**What this document does not cover.** The budget of an Anthropic model whose
`contextTokens` leave 64 tokens or fewer to read once its `maxOutputTokens`
and the prompt are taken from them.

**What an offset counts.** An offset into a text counts Unicode code points
from the start of the text, exactly as it was decoded
([W3C-SELECTORS.md](./W3C-SELECTORS.md)), and so does every length a rule below
states: the size of a piece, a cursor, the context around a span, the tokens
of a prompt. A character outside the Basic Multilingual Plane is one code
point, where a string of UTF-16 code units has two for it.
[`definitions/tables/text/offset_cases.ml`](../definitions/tables/text/offset_cases.ml)
holds the count.

## Configuration

Each refusal to start is written in the line of
[`definitions/tables/service_environment/boot_refusals.ml`](../definitions/tables/service_environment/boot_refusals.ml),
once, to stderr, in the words
[`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml) states under `boot`, by
the name each clause gives it.

- **B1.** A Worker service reads one document, a
  [`WorkerConfig`](../definitions/schemas/worker/worker_config.ml), from the path its
  `--config` flag names: `--config <path>` or `--config=<path>`. It defaults
  nothing the document leaves out, and reads no other configuration. Started
  without the flag, or with no path after it, it is refused, `unnamed`, and
  exits with status 1.
  *Held by `worker-service/boot`.*
- **B2.** A path that names no file, a file that is not JSON, and a document
  the schema refuses are each refused the same way: one line on stderr that
  begins `[fatal] ` and names the path, and exit status 1: `unreadable`,
  `not-json` and `invalid`. A document the schema refuses is refused for its
  first fault, by the way to the member at fault and why it is one, in the
  words every SDK says a fault in
  ([`definitions/tables/client/fault_words.ml`](../definitions/tables/client/fault_words.ml)),
  and never by a value found in the document. An entry of `engines` that
  states `reads` is one that reads files, and any other has a model ([The
  agent](#the-agent)): its faults are those of its kind.
  *Held by `worker-service/boot`.*
- **B3.** The document carries no secret. The key the service proves itself
  with at every knowledge base is `XYNOLOG_OIDC_CLIENT_KEY` in its
  environment: an RSA private key, PEM and unencrypted. Each knowledge base
  names the client its issuer holds the key's public half on
  (`knowledgeBases[<k>].identity`'s `clientId`): the service's account there.
  Each sign-in carries an assertion signed with the key (RFC 7523,
  `private_key_jwt`; `definitions/tables/session/client_assertion_cases.ml`), and no
  secret. With the key unset or empty it is refused, `key-unset`; with a key
  it cannot read, `key-unreadable`; and with one that is not RSA,
  `key-not-rsa`; each exiting with status 1. Nothing it writes carries the
  key.
  *Held by `worker-service/boot`.*
- **B4.** A provider's key is named, not stated: an engine's `apiKeyEnv` is
  the name of the environment variable that holds it. Which providers take a
  key, and what each is called, is
  [`definitions/tables/inference/provider_keys.ml`](../definitions/tables/inference/provider_keys.ml)'s
  to say. When the variable an engine names is unset or empty, the service is
  refused, `api-key-unset`, and exits with status 1. The line says which
  member named the variable and never what it named: a key written where the
  name belongs is a value found in the document, and nothing the service
  writes carries it. An engine whose provider always takes a key and names no
  variable for one is refused by
  `knowledgeBases[<k>].engines[<index>].apiKeyEnv` too, `api-key-unnamed`,
  which carries the factory's refusal, `key-required`. An engine of `google`,
  `openai` or `together` is made with what a model catalogue says of its
  model, which those providers' APIs do not: the document's `modelCatalogue`
  is the catalogue file's path, which every document states, and the service
  refuses to start, by that member, where the file cannot be read, where it
  states nothing of the engine's model, and where the least reasoning effort
  it names of the model is one the provider has no level for
  ([D26](#the-request)): `catalogue-refused`, which carries
  `catalogue-unreadable`, `catalogue-lacks-model` or `effort-unsendable`. No
  other engine has the file read. An implementation that makes no client of an
  engine's provider, or that can make none, refuses to start by
  `knowledgeBases[<k>].engines[<index>].engine.provider`, `provider-unmade`,
  which carries `not-made` or `unready`: it serves only a document whose every
  engine it can make.
  *Held by `worker-service/boot`, for a variable that is not set and for a document that states no catalogue, by `worker/tests/boot.rs` and `worker/src/tests/config.rs`, for the Worker's own refusals, and by `images/packages/rust/inference-drivers/tests/factory.rs`, `images/packages/rust/inference-drivers/tests/google/catalogue.rs` and `images/packages/rust/inference-drivers/tests/unready.rs`, for what each carries.*
- **B5.** All of the above is settled before anything is dialled. A service
  that refuses to start has asked nothing of the issuer, the gateway or a
  provider.
  *Held by `worker-service/boot`.*
- **B6.** Whatever ends a service with status 1 before its health answers is
  said as the refusals above are: one line on stderr that begins `[fatal] `
  and says why. A service every knowledge base of which refuses it before any
  is confirmed ends so ([R5](#knowledge-bases)), and so does one that cannot
  listen on its `port`, `cannot-listen`; the health of neither ever answers.
  Nothing either writes carries the key.
  *Held by `worker-service/boot`.*
- **B7.** No two of `knowledgeBases` name one `domain`: a worker is one agent
  at a knowledge base. A document in which two do is refused, `domain-twice`,
  naming the later entry and the earlier, and the service exits with status 1.
  The line names no domain.
  *Held by `worker-service/boot`.*
- **B8.** An entry of `engines` that has a model does not claim to give a
  resource its text, and one that reads files does nothing else ([The
  agent](#the-agent)). A document in which a filter of an entry's `jobs`
  is for `anchored-text` is refused, `text-by-a-model`, and the service
  exits with status 1.
  *Held by `worker-service/boot`.*
- **B9.** A document with an entry that reads files has the service start each
  process it opens them in, as [W5](#giving-a-resource-its-text) has it, and ask
  its program for its version. One that cannot be started so, or does not say,
  refuses the start, `reader-unready`, and the service exits with status 1.
  *Held by `worker-service/boot`, for an OCR engine that is not there.*

## The agent

A Worker service is an **agent** at each knowledge base its document's
`knowledgeBases` names: the account that knowledge base's issuer holds the
worker's key on, signed in, holding no role ([RBAC.md §
A worker is no service](./RBAC.md#a-worker-is-no-service)). At each it runs
one **engine** for each entry of that knowledge base's `engines`. Most are a
provider and a model, with the jobs the service does with them and where the
provider is reached. One of the other kind has no model: it is the programs
the service reads a file with, and its entry's `reads` is the types of file
whose text it gives a resource ([Giving a resource its
text](#giving-a-resource-its-text)). An engine is no part of who the agent
is. Each engine is a **worker** in the sense of
[WORKER-CONTRACT.md](./WORKER-CONTRACT.md), made when the service starts, with
an id of its own at each knowledge base: it holds one job at a time, and the
engines of one service work at once.
The knowledge bases are apart: each has its own sign-in, stream, claims, name
and limits, and none waits on another ([Knowledge bases](#knowledge-bases)).
Two knowledge bases that name one engine share its provider's client.

- **G1.** At each knowledge base the service signs in once, as its account
  there: it is granted a token for the client `identity.clientId` names at the
  issuer `identity.issuer` names, and that token is its bearer at that
  knowledge base's gateway. The agent's DID there is the one that gateway
  answers `GET /api/users/me` with. The service uses it as answered, and
  derives it from nothing else. No engine signs in for itself.
  *Held by `worker-service/started`, `worker-service/knowledge_bases`.*
- **G2.** At each knowledge base, once it is confirmed
  ([R1](#knowledge-bases)), the service opens one stream of its own, and every
  engine of that knowledge base claims and runs its jobs over it. It names
  what a worker's stream names
  ([WORKER-CONTRACT S1](./WORKER-CONTRACT.md#the-stream)), and the reply
  channels of what the service asks itself: `browse:resource-requested`
  ([J1](#what-a-job-reads)), `browse:annotation-requested`
  ([Y7](#generation)) and `job:list-requested` ([N4](#declines)). It names no
  scope.
  *Held by `worker-service/started`.*
- **G3.** Each engine is listed as a worker that `accepts` its entry's `jobs`, as
  given, and no other filter. One that reads files is listed with a filter for
  each type of its entry's `reads`, in its order, and no other: `{"jobType":
  "yield", "params": {"yields": "anchored-text", "mediaType": <type>}}`.
  *Held by `worker-service/started`.*
- **G4.** A job is run by the engine whose claim it answered, on that engine's
  provider and model, and every message about it is sent under the agent's
  token. That token is how the record knows who did the job
  ([ARCHIVIST.md § Attribution](./ARCHIVIST.md#attribution)), and what the job
  makes states no agent.
  *Held by `worker-service/started`, `worker-service/knowledge_bases`.*
- **G5.** A knowledge base's issuer decides what the agent is called there: it
  is the `name` in the agent's token, which the gateway passes on to the record
  when the agent first says something
  ([TRANSPORT-HTTP.md § POST /bus/emit](./TRANSPORT-HTTP.md#post-busemit)).
  The service says no name itself. Readers name the agent from its profile, as
  they name a person.
  *Held by `worker-service/started`, `worker-service/knowledge_bases`.*
- **G6.** What it does a job with, the service says itself: the job's
  `instrument` ([ARCHIVIST.md § What it was done
  with](./ARCHIVIST.md#what-it-was-done-with)), which is one thing, its
  `name` the engine's model and its `provider` the engine's provider. What
  an engine that reads files does a job with is its programs, and
  [W8](#giving-a-resource-its-text) says how it names them. Its `settings`
  are those that hold for the whole job: the `temperature` the model is
  asked at, where its requests carry one ([D1](#the-request),
  [D20](#the-request), [D23 to D25](#the-request)), and, for a job that
  makes a resource, `maxTokens`, the length of [Y2](#generation). A job with
  neither, as a `mark` job on an Anthropic engine, states no `settings`. The
  instrument is worked out when the job is claimed, so it is the same
  whatever comes of the job: on each `mark:commit`, on the upload of what it
  makes, and on the `job:settle` that ends it. No other message of a job
  carries one. Neither does an end that the SDK says of itself
  ([WORKER-CONTRACT L8](./WORKER-CONTRACT.md#the-attempt)): when the service
  stops ([P2](#stopping)), of a job that an earlier run of the service was
  doing, and of one whose params are not its type's
  ([WORKER-CONTRACT R3](./WORKER-CONTRACT.md#the-claimed-job)).
  *Held by `worker-service/started`, `worker-service/knowledge_bases`, `worker-service/highlighting`, `worker-service/declines`, `worker-service/failures`, `worker-service/yield`, `worker-service/on_anthropic`, `worker-service/stop`, but for the `temperature` of a Google, an OpenAI or a Together engine, which no case holds.*

## Knowledge bases

What happens at one knowledge base happens there alone. The service starts
every knowledge base of its document at once, and each is, at any moment,
`starting` (signing in, opening its stream, confirming it, or waiting to start
again), `working` (confirmed, its engines claiming), or `refused`.

- **R1.** Once it has signed in at a knowledge base, and before it opens its
  stream there, the service asks the knowledge base which it is:
  `browse:kb-requested`, asked again while nothing answers there
  (`bus.peer-unavailable`), as every service asks it while the Archivist is
  not there to answer. It asks on a stream of its own, which names that
  request's replies and nothing else, and closes it before
  it opens its stream there. A knowledge base whose answer's `domain` is the entry's `domain`
  is confirmed, and is `working`; the service says so in its log, as
  [`definitions/tables/service_telemetry/messages.ml`](../definitions/tables/service_telemetry/messages.ml)
  states `confirmed`, with the entry's `domain` and the agent's DID there.
  One whose answer names another domain, or that answers `browse:kb-failed`
  with any other failure, is refused
  ([R2](#knowledge-bases)): its stream there is never opened, so nothing is
  said there and none of its engines claims. One that gives no answer within
  the request's deadline, or none for as long as it is asked again, is trouble
  ([R3](#knowledge-bases)). Told to stop while it asks, the service asks no
  more.
  *Held by `worker-service/knowledge_bases`, and by `images/packages/rust/service/tests/knowledge_base.rs`, for its asking again and its being told to stop while it asks, by `worker/tests/boot.rs`, for the stream it asks on being closed before its own opens, and by `worker/src/tests/life.rs`, for no answer being trouble.*
- **R2.** A refused knowledge base stays refused until the service is started
  again: its stream is closed, its engines claim nothing there, and the
  service does not sign in there again. A knowledge base is refused when its
  issuer refuses the sign-in, and when its gateway refuses to name the agent,
  in an answer the `refresh` rule does not try again
  ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml): the same
  account gets the same answer); and as R1 says. The service
  says each refusal once in its log, as
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml) states `refused`, and
  nothing that carries the key or a token.
  *Held by `worker-service/knowledge_bases`.*
- **R3.** Any other trouble at a knowledge base ends that knowledge base's
  work, and the service starts it again: a sign-in that gets no answer, or an
  answer the `refresh` rule tries again; a confirmation not answered
  ([R1](#knowledge-bases)); its stream closed, so that nothing more can be
  claimed there; and a held job that stalls ([P4](#stopping)). A stream that
  drops is not trouble: it is `reconnecting`, and the SDK opens it again by
  itself ([TRANSPORT-CONTRACT § State](./TRANSPORT-CONTRACT.md#state)), on
  that same backoff, while the knowledge base keeps its work and its jobs.
  Ending it ends each job still held there as `failed`, `transient`:
  `job-stalled` for one that stalled, and `base-in-trouble` for any other. It
  closes the stream, and starting it again signs in afresh. An end that was not
  answered before the stream closed is said on the next one, before that
  engine claims ([WORKER-CONTRACT L7](./WORKER-CONTRACT.md#the-attempt)). A job
  is not given back for such trouble: one that stalls whoever does it would
  otherwise be tried for ever. The first start again waits the
  SDK's `reconnectMs`, and each further one twice the one before, up to
  `maxReconnectMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)); a
  knowledge base confirmed again starts its next trouble from `reconnectMs`.
  The service says each in its log, as
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml) states `trouble`, with
  how long it waits. The other knowledge bases keep their streams and their
  jobs throughout.
  *Held by `worker-service/knowledge_bases`.*
- **R4.** The service's health first answers once a knowledge base is
  confirmed ([H1](#health)). Until then, every knowledge base that is not
  refused is starting, or waiting to start again as R3 says.
  *Held by `worker-service/knowledge_bases`.*
- **R5.** A service every knowledge base of which is refused exits with status
  1, for whatever supervises it to start it again with a document or a grant
  that has changed. When none was confirmed first, it ends as B6 says: one
  line on stderr, `none-admits`, after each refusal's own line in its log.
  *Held by `worker-service/boot`, for a service none of whose knowledge bases was confirmed, and by `images/packages/rust/worker-agent/src/tests/knowledge_base.rs`, for one that a knowledge base confirmed and then refused.*

## Health

- **H1.** The service answers `GET /health` on the document's `port`, with no
  token asked, once a knowledge base is confirmed ([R4](#knowledge-bases)):
  `200`, `application/json`, and a
  [`WorkerHealth`](../definitions/schemas/worker/worker_health.ml):
  `{"status": "ok", "knowledgeBases": [...]}`.
  `knowledgeBases` has one entry for each of the document's, in its order:
  its `domain` and its `state` ([Knowledge bases](#knowledge-bases)), and, for
  one that is `working`, the agent's `did` there and its `engines`. A
  knowledge base that is `starting` or `refused` has no `did` and no
  `engines`. `engines` has one entry for each engine of that knowledge base,
  in the order of the document: its `engine` (the entry's, and none for one
  that reads files), its `jobs`, the filters it is listed with
  ([G3](#the-agent)), and what a worker can say of itself
  ([WORKER-CONTRACT V1](./WORKER-CONTRACT.md#liveness)):
  `lastQueuedEventAt`, `lastClaimAt`, `lastFinishedAt` and `lastActivityAt`,
  each an instant or `null`; `activeJob`, `null` or the held job's `jobId`,
  `type` and `since`; and `jobsCompleted`. The path is matched without its
  query string: `GET /health?probe=1` is answered as `GET /health` is. A
  request of any other path, and a request of `/health` by any other method,
  is answered `404` with no body.
  *Held by `worker-service/started`, `worker-service/knowledge_bases`.*

## Limits

A Worker service holds the keys to its providers, so it is what can say what
each of its models can take.

- **M1.** An engine with a model is listed as a worker with its `engine` and,
  once they are known, its `limits`: `contextTokens`, `maxOutputTokens` and
  `acceptsTemperature`
  ([WORKER-CONTRACT G1](./WORKER-CONTRACT.md#saying-who-works-here)). One that
  reads files is listed with neither.
  *Held by `worker-service/limits`.*
- **M2.** An Ollama model's limits are asked of its provider: `POST
  <baseUrl>/api/show` with `{"model": <model>}`. The context length is the
  member of `model_info` named `<architecture>.context_length`, where
  `<architecture>` is `model_info`'s `general.architecture`, or failing that
  any member whose name ends `.context_length`. One that is no whole number
  above 0 states no length, and is passed over. It is stated as both
  `contextTokens` and `maxOutputTokens`: what goes in and what comes out share
  one window. `acceptsTemperature` is `true`.
  *Held by `worker-service/limits`.*
- **M3.** An engine asks for its model's limits once, when its knowledge base's
  stream has opened, and keeps the answer. The service does not wait for it to
  say who works there: the engine is listed without `limits`, claims, and is
  listed again when they are known. An answer it could not get is not kept, and
  the service logs it, as
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml)
  states `limits-unlearned`. The provider is asked again when a job needs the
  limits and when the stream opens again, and at no other time. A job that
  needed the answer fails ([F14](#failures)); one that needs it while the
  provider is being asked waits for that answer, and asks nothing itself.
  *Held by `worker-service/limits`, and by `images/packages/rust/worker-agent/src/tests/engine.rs`, for what is logged.*
- **M4.** What a job learns of its model's limits is kept as well, and the
  engine is listed with it from then on.
  *Held by `worker-service/limits`.*
- **M5.** An Anthropic model's limits are asked of its provider in one
  request, `GET <baseUrl>/v1/models/<model>`. It carries the engine's key
  ([B4](#configuration)) as `Authorization: Bearer <key>`, and
  `anthropic-version: 2026-10-21`, as every request of an Anthropic engine
  does. Its `max_input_tokens` is stated as `contextTokens` and its
  `max_tokens` as `maxOutputTokens`, each a ceiling of its own.
  `acceptsTemperature` is `false`: under that version of its API, the
  provider refuses a `temperature` on every model.
  *Held by `worker-service/limits`, `worker-service/on_anthropic`.*
- **M6.** A Google model's limits are asked of its provider in one request,
  `GET <baseUrl>/v1beta/models/<model>`, `<model>` the model's name as one
  segment of the path, a `/` in it written `%2F`, with the engine's key as
  `x-goog-api-key`, as every request of a Google engine carries it. Its
  `inputTokenLimit` is stated as `contextTokens` and its `outputTokenLimit` as
  `maxOutputTokens`, each a ceiling of its own, and neither is taken from
  anything else: an answer without both, or with one that is no whole number
  of at least 1, states no limits ([F14](#failures)). `acceptsTemperature` is
  what the model catalogue ([B4](#configuration)) says of the model, and is
  left out where it says nothing.
  *Held by the `limits` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), which each implementation's own tests run.*
- **M7.** An OpenAI model's limits are the model catalogue's, and its provider,
  which states none, is asked nothing. `contextTokens` is the most input the
  catalogue says the model takes, or its window where the catalogue states no
  such number, and `maxOutputTokens` is what it says the model writes.
  `acceptsTemperature` is what the catalogue says, and is left out where it
  says nothing; but of a model it says takes a temperature, whose least
  reasoning effort is not `none`, it is `false`, since such a model is sent
  none ([D24](#the-request)).
  *Held as [M6](#limits) is.*
- **M8.** A Together model's window is asked of its provider in one request,
  `GET <baseUrl>/models`, with the engine's key as `Authorization: Bearer
  <key>`, as every request of a Together engine carries it. The answer is an
  array, and the model's entry in it the one whose `id` is the model:
  `contextTokens` is its `context_length`, or, where that is no whole number
  of at least 1, the window the model catalogue states, which the service logs,
  `together-window`; and where the catalogue says the model takes less input
  than that window, the most it takes. `maxOutputTokens` is what the catalogue
  says the model writes, or `contextTokens` where that is less.
  `acceptsTemperature` is as [M6](#limits) says.
  *Held as [M6](#limits) is.*

## What a job reads

- **J1.** For a `mark` job
  the service first reads the resource's description on the bus:
  `browse:resource-requested` with the job's `resourceId`. The resource's
  media type is the `mediaType` of the description's display, the
  representation whose `rel` is `display`, without its parameters and in lower
  case: the record has it as it was given.
  *Held by `worker-service/highlighting`, `worker-service/on_pdf`, `worker-service/text`.*
- **J2.** Where the text comes from follows the media type's `textSource` in
  the [media-type registry](../definitions/tables/media_types/registry.ml). For
  `decode`, the text is the resource's bytes, read from the gateway (`GET
  /resources/{id}`, under the agent's token) and decoded as
  [W3C-SELECTORS.md](W3C-SELECTORS.md#the-text-of-a-resource) says. For
  `derived`, the text is the resource's anchored text, read as
  [W3C-SELECTORS.md](W3C-SELECTORS.md#the-anchored-text-of-a-resource) says
  and as an SDK reads it: by its media type, in one request, under the agent's
  token. The service reads none of the display's bytes for a `mark` job, and
  never works the text out for one. For `none`, the job is not done ([N3](#declines)).
  *Held by `worker-service/highlighting`, `worker-service/on_pdf`, `worker-service/declines`.*
- **J3.** A job that makes a resource reads nothing before it generates.
  Everything its model is told of its source is the context in the job. The
  passages its citations cite are read once the resource is made
  ([Y7](#generation)). What a job that gives a resource its text reads is
  [W2 and W3](#giving-a-resource-its-text)'s to say.
  *Held by `worker-service/yield`.*

## Detection

A `mark` job is a **detection**: the service asks its model for spans of the
resource's text, anchors each in the text, and commits an annotation for each.
A job's work is divided into **units**, the grain it checkpoints at. A
highlighting, commenting or assessing job is one unit, named by its
motivation; a linking job is one unit for each of its `entityTypes`; a tagging
job is one unit for each of its `categories`.

### The request

- **D1.** On an Ollama engine a generation is `POST <baseUrl>/api/generate`
  with `model`, `prompt`, `stream: false`, `think: false`, `options`
  (`num_predict`, `num_ctx` and `temperature`), and, when the answer is to be
  an array of objects, `format`: `{"type": "array", "items": <schema>}`,
  `<schema>` the element
  [`definitions/tables/worker/answer_formats.ml`](../definitions/tables/worker/answer_formats.ml) states.
  Nothing else is sent. Before an engine's first generation it asks its
  model's limits ([M2](#limits)).
  *Held by `worker-service/highlighting`.*
- **D2.** A detection's `temperature` is `0`. Its prompt is the kind's
  ([The five kinds of mark job](#the-five-kinds-of-mark-job)), carrying one
  piece of the text.
  *Held by `worker-service/highlighting`, `worker-service/prompts`.*
- **D3.** The token budget is worked out from the model's window and the
  prompt, and from nothing about the text. A text of `n` code points is
  `ceil(n / 4)` tokens. With `C` the model's `contextTokens` and `S` the
  tokens of the prompt around an empty text: `available = C − S`; `input =
  floor(available / 3)`; `output = available − input`. When `output` is over
  9000, `input` becomes `floor(input × 9000 / output)` and `output` becomes
  9000. Then `input` is the lesser of itself and `floor(output / 2)`. An
  `input` of 64 or less fails the job as deterministic, `window-too-small`,
  with nothing asked of the model: the window is too small, and is as small on
  every attempt. `num_predict` is `output`. With `P` the tokens of the whole
  prompt, `num_ctx` is the lesser of `C` and `P + num_predict + ceil(P × 0.2)
  + 64`.
  *Held by `worker-service/highlighting`, `worker-service/chunks`, `worker-service/prompts`, `worker-service/code_points`, `worker-service/failures`.*
- **D20.** On an Anthropic engine a generation is `POST <baseUrl>/v1/messages`
  with `model`, `max_tokens`, `messages` (one message, of `role` `user`, whose
  `content` is the prompt), and, when the answer is to be an array of objects,
  `output_config`: `{"format": {"type": "json_schema", "schema": {"type":
  "array", "items": <schema>}}}`, with D1's `<schema>`. Nothing else is sent,
  but `stream` by a long generation ([Y9](#generation)). No `temperature` is
  sent, whatever [D2](#the-request) or the job says ([M5](#limits)). The
  answer is the text of the message, and why the model stopped is its
  `stop_reason`. Before an engine's first generation it asks its model's
  limits ([M5](#limits)). A model that does not report
  `capabilities.structured_outputs.supported` as `true` is not asked for an
  array of objects: a job that needs one fails as deterministic, with no
  generation asked for ([F13](#failures)).
  *Held by `worker-service/on_anthropic`.*
- **D21.** On an Anthropic engine the budget of [D3](#the-request) is worked
  out from the model's two ceilings. With `M` its `maxOutputTokens`: `output
  = M`, and `input = C − M − S`. When `output` is over 10666, `input` becomes
  `floor(input × 10666 / output)` and `output` becomes 10666. That is what a
  model writes in five minutes at 128,000 tokens an hour, the rate
  Anthropic's library reckons by; the 9000 of [D3](#the-request) is the same
  at 108,000, the rate taken of a provider that states none. Then `input` is
  the lesser of itself and `floor(output / 2)`. `max_tokens` is `output`, and
  there is no `num_ctx`.
  *Held by `worker-service/on_anthropic`.*
- **D22.** On a Google, an OpenAI or a Together engine the budget is
  [D3](#the-request)'s where the model's `maxOutputTokens` is not less than
  its `contextTokens`, the two then taken to share one window. Otherwise it is
  [D21](#the-request)'s, with 9000 in the place of 10666, these providers
  stating no rate; and where that leaves no `input`, because the ceiling all
  but fills the window, it is [D3](#the-request)'s. The length asked for is
  `output`, and there is no `num_ctx`.
  *Held by the `budget` cases of [`definitions/tables/worker/chunk_plan_cases.ml`](../definitions/tables/worker/chunk_plan_cases.ml), which each implementation's own tests run.*
- **D23.** On a Google engine a generation is `POST
  <baseUrl>/v1beta/models/<model>:generateContent`, `<model>` as [M6](#limits)
  writes it, with `contents` (one, of `role` `user`, whose one part's `text`
  is the prompt), `store` `false`, so that nothing of it is kept, and
  `generationConfig`: `maxOutputTokens`, the length; `temperature`, where the
  model catalogue says the model takes one, and not where it says otherwise or
  nothing; and `thinkingConfig`, the least thinking the catalogue says the
  model can be given. That is a `thinkingBudget` of 0 where its thinking can
  be turned off or its least budget is 0; otherwise a `thinkingLevel`, the
  least of the efforts named, in capitals; otherwise a `thinkingBudget` of its
  least budget; and nothing where the catalogue names none of these. The two
  are never sent together. When the answer is to be an array of objects it has
  also `responseMimeType` `application/json` and `responseJsonSchema`,
  `{"type": "array", "items": <schema>}`, with [D1](#the-request)'s
  `<schema>`. Nothing else is sent.
  *Held by the `requests` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), which each implementation's own tests run.*
- **D24.** On an OpenAI engine a generation is `POST <baseUrl>/responses`,
  with the engine's key as `Authorization: Bearer <key>`: `model`, `input`
  (the prompt), `max_output_tokens` (the length), `store` `false`,
  `reasoning`, `{"effort": <effort>}`, where the model catalogue names the
  model's efforts, `<effort>` the least of them; and `temperature`, where the
  catalogue says the model takes one and no effort but `none` is sent. When
  the answer is to be an array of objects it has also `text`, `{"format":
  {"type": "json_schema", "name": "elements", "strict": true, "schema":
  <object>}}`. The provider holds a reply to an object whose every property
  is required, so `<object>` has one property, `elements`, the array, whose
  element is [D1](#the-request)'s `<schema>` with every property required,
  and one it does not require taking null too. The array is read out of the
  answer's `elements`, and a property that is null in it, and that `<schema>`
  does not require, is left out. Nothing else is sent.
  *Held as [D23](#the-request) is, and by the `answers` of the same table.*
- **D25.** On a Together engine a generation is `POST
  <baseUrl>/chat/completions`, with `model`, `messages` (one, of `role`
  `user`, whose `content` is the prompt), `max_tokens` (the length),
  `temperature` as [D23](#the-request) says, and the least thinking the model
  catalogue says the model can be given: `reasoning` `{"enabled": false}`
  where its thinking can be turned off, and otherwise `reasoning_effort`, the
  least of the efforts named, where it names any. When the answer is to be an
  array of objects it has also `response_format`, `{"type": "json_schema",
  "json_schema": {"name": "elements", "schema": {"type": "array", "items":
  <schema>}}}`, with [D1](#the-request)'s `<schema>`. Nothing else is sent.
  *Held as [D23](#the-request) is.*
- **D26.** The efforts of [D23 to D25](#the-request) are, from the least,
  `none`, `minimal`, `low`, `medium`, `high`, `xhigh` and `max`. Google's API
  has no level for `none` or `max`: where one of those is the least the
  catalogue names, and nothing else [D23](#the-request) says comes before it,
  no client is made for the model, and the service refuses to start,
  `catalogue-refused`, which carries `effort-unsendable`
  ([B4](#configuration)).
  *Held by the `unmade` and the `requests` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), which each implementation's own tests run.*
- **D27.** The answer of a generation on a Google, an OpenAI or a Together
  engine is one text, and why the model stopped is in the words `end_turn`,
  for one that finished, `max_tokens`, for one cut off, and otherwise the
  provider's own, or `unknown` where it states none.
  - Google's text is its one candidate's parts, those of `thought` `true`
    aside, joined. Its `finishReason` `STOP` is `end_turn`, and `MAX_TOKENS`
    `max_tokens`.
  - OpenAI's text is the one `output_text` of the messages of its `output`
    whose `phase` is `final_answer` or not stated. Its `status` `completed` is
    `end_turn`. `incomplete` is `max_tokens` for the reason
    `max_output_tokens`, and for another that reason, or `incomplete` where
    none is stated.
  - Together's text is its one choice's `message.content`. Its
    `finish_reason` `stop` or `eos` is `end_turn`, and `length` `max_tokens`.

  An answer of more than one text is none ([F4](#failures)). What the provider
  counts is read of `promptTokenCount` and of `candidatesTokenCount` and
  `thoughtsTokenCount` together, either of which stated alone is the whole; of
  `input_tokens` and `output_tokens`; and of `prompt_tokens` and
  `completion_tokens`. What it does not state is not counted.
  *Held by the `answers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), which each implementation's own tests run.*
- **D28.** Whether an engine's model holds a reply to a schema is known with no
  generation asked for, and a service may ask it before any. Of an Ollama
  model it is so. Of an Anthropic model it is what the provider answers the
  request that learns its limits ([M5](#limits)), which is sent where that
  answer is not kept already; where the request fails, as [F14](#failures)
  says, it is not known, and is asked for again the next time. Of a Google, an
  OpenAI and a Together model it is the model catalogue's word, and the
  provider is asked nothing. A model not known to hold one is refused in the
  words of [F13](#failures), as a job that needs one is.
  *Held by the `requests` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), for a Google, an OpenAI and a Together model: each array there is asked of a model that holds one, or fails in those words. Held by `images/packages/rust/inference-drivers/tests/anthropic/limits.rs` and `images/packages/rust/inference-drivers/tests/ollama/limits.rs` for the other two.*

### Pieces

- **D4.** The text is asked about a piece at a time. A piece is at most `size
  × 4` code points, and `size` opens at `input`. Cut from `at`, a piece ends at
  `at + size × 4` or the end of the text, whichever comes first. When that is
  short of the end of the text, the piece is ended earlier: at the last
  paragraph break (two line ends) at or before it, or failing that just after
  the last full stop followed by a space, or failing that at the last space.
  A break counts only when it is more than `size × 2` code points past `at`,
  and with none that does the piece is not shortened. The prompt carries the
  piece with the white space at its ends taken off. The next piece starts 256
  code points before this one ended, so that a span at the cut is seen whole by
  one of the two, or where this one ended when that would be no further on
  than this one started. A piece that reaches the end of the text is the last.
  *Held by `worker-service/chunks`, `worker-service/code_points`.*
- **D5.** A span two pieces both see is one annotation. Two proposals alike in
  motivation, place and body are counted twice as found and committed once:
  within a job for highlighting, commenting, assessing and tagging, and within
  an entity type for linking.
  *Held by `worker-service/chunks`, `worker-service/assessing`, `worker-service/code_points`.*
- **D6.** `size` holds from piece to piece when the provider reports no token
  usage.
  *Held by `worker-service/chunks`.*
- **D7.** When the provider reports usage, `size` follows it: a piece whose
  answer used less than half of `output` makes the next piece half as large
  again, and one that used more than eight tenths makes it seven tenths the
  size. `size` is never under the lesser of `input` and 128, nor over the
  greater of `input` and `C − S − output`.
  *Held by `worker-service/on_anthropic`.*

### Anchoring

- **D8.** The model is asked for the text of each span, `exact`, and for what
  stands before and after it, and never for an offset. The service finds
  `exact` in the whole text. Found once, the span is there. Found more than
  once, it is the first occurrence whose surroundings carry the model's
  `prefix` and `suffix`, and the first occurrence of all when none does or the
  model gave neither. A `prefix` or `suffix` that is empty or only white space
  is not given. Found nowhere, `exact` is looked for again, three ways in
  turn: without regard to white space or to the form of quotation marks and
  dashes; without regard to letter case; and as the stretch of the text the
  fewest edits from it. The first two may find several places, and the
  model's `prefix` and `suffix` choose among them as they do among
  occurrences. For the third an edit is one code point inserted, deleted or
  replaced, and the most allowed is one for every twenty code points of
  `exact`, rounded down, with no minimum: an `exact` of fewer than twenty code
  points is allowed none. The stretch may be longer or shorter than `exact`
  by as much as is allowed, and of several the fewest edits away it is the
  first in the text; of those that begin at the same place, the one nearest
  `exact` in length, and of two as near the shorter. The span is the text's
  own words, never the model's spelling of them. An `exact` that is empty or
  only white space, or that none of these finds, is no span: the proposal
  makes no annotation, and is counted in the job's `found` and in its `errors`
  ([D15](#committing-and-where-a-job-stands)). A proposal that is not an
  object with a string `exact`, and the other members its kind requires, is
  no proposal: it is neither committed nor counted. The service logs a
  proposal whose words are nowhere, `proposal-unfound`, `tag-unfound` in a
  tagging job and `mention-unfound` in a linking one; an element of a linking
  job's answer that is no proposal, `mention-malformed`; how many of the
  elements of a commenting or a tagging job's answer are proposals,
  `proposals-read`; and a span whose place may not be the one the model
  meant, `anchored-in-doubt`: the first of several that nothing chose among,
  or one that only a looser search found.
  *Held by `worker-service/highlighting`, `worker-service/linking`, `worker-service/commenting`, `worker-service/anchoring`, `definitions/tables/annotations/reconcile_cases.ml`, and by `images/packages/rust/worker-jobs/tests/parsers.rs`, `images/packages/rust/worker-jobs/tests/jobs/mark/linking.rs` and `images/packages/rust/worker-jobs/tests/jobs/mark/counts.rs`, for what is logged.*
- **D9.** A span on text is anchored by two selectors: a
  `TextPositionSelector`, the offsets of its first code point and of the one
  after its last; and a `TextQuoteSelector`, its `exact`, with `prefix` and
  `suffix`. Those two are the text's own and never the model's: the 64 code
  points before the span and the 64 after, each extended by up to 32 more
  until the character beyond is white space or one of ``. , ; : ! ? ' " ( )
  [ ] { } < > / \``. A span at the start of the text has no `prefix`, and one
  at its end no `suffix`.
  *Held by `worker-service/highlighting`, `worker-service/commenting`, `worker-service/tagging`, `worker-service/code_points`.*
- **D10.** A span of a PDF is anchored by where its text is on the page, and
  by no offset: one `FragmentSelector` for each line it is on, top line first,
  `conformsTo` `http://tools.ietf.org/rfc/rfc3778`, with the value
  `page=<page>&viewrect=<x>,<y>,<width>,<height>`; and then the
  `TextQuoteSelector` of [D9](#anchoring). The anchored text gives each run
  of the text its page and rectangle. Runs of one page whose `y` is within 2
  points of the line's first run are one line. A line's rectangle spans the
  runs the span touches, a run the span covers only part of counted in
  proportion to the code points covered; its `y` is the lowest of the runs',
  and its height reaches the highest top.
  *Held by `worker-service/on_pdf`.*

### The annotation

- **D11.** An annotation a detection commits has `@context`
  `http://www.w3.org/ns/anno.jsonld`, `type` `Annotation`, its `id`, its
  `motivation`, `created`, a
  `target` of `type` `SpecificResource` with the resource as `source` and the
  span's `selector`, and the `body` of its kind, when its kind has one. It
  states no `creator` and no `generator`: who asked for the job, and who did
  it, are the record's to say. It states no `instrument`: the commit does
  ([G6](#the-agent)). It
  states no `modified`: `created` is the moment it was built, and what
  becomes of it afterwards is the record's to say too. It is the annotation
  of a span that
  [`definitions/tables/annotations/builder_cases.ml`](../definitions/tables/annotations/builder_cases.ml)
  states, as every SDK's `annotationOfSpan` builds one.
  *Held by `worker-service/highlighting`, `definitions/tables/annotations/builder_cases.ml`.*
- **D12.** Its `id` is what the annotation is, hashed
  ([WORKER-CONTRACT A2](./WORKER-CONTRACT.md#committing-annotations)): the
  first 21 characters of the base64url SHA-256 of the canonical JSON of
  `resourceId`, `motivation`, `anchor` and, when the annotation has one,
  `body`. `anchor` is `<start>:<end>:<exact>`, the span's offsets in the text
  the model was asked about, in code points, for a PDF as for any other.
  Canonical JSON has the members of every object in order of their names by
  code point, arrays in their own order, and no white space
  ([`definitions/tables/annotations/id_cases.ml`](../definitions/tables/annotations/id_cases.ml)).
  *Held by `worker-service/highlighting`, `worker-service/commenting`, `worker-service/assessing`, `worker-service/linking`, `worker-service/tagging`, `worker-service/on_pdf`, `worker-service/code_points`.*

### Committing, and where a job stands

- **D13.** The annotations of each piece are committed as one batch, through
  the held job ([WORKER-CONTRACT A1, A4 and
  A5](./WORKER-CONTRACT.md#committing-annotations)), in the order the model
  proposed them. Once the batch is established the service emits
  `job:checkpoint`, with the cursor of every unit the job has begun, finished
  or not: each as the job was claimed with it
  ([WORKER-CONTRACT R2](./WORKER-CONTRACT.md#the-claimed-job)), until this
  attempt establishes a batch of that unit, and from then where this attempt
  has taken it. A unit's cursor is `next`, the offset its next piece starts at,
  or the length of the text after its last, in code points; `size`, the size
  its last piece was cut at; and its `found`, `emitted` and `errors` so far.
  Only then is the next piece asked about. A piece with nothing to commit
  commits nothing and is checkpointed all the same.
  *Held by `worker-service/highlighting`, `worker-service/chunks`, `worker-service/code_points`, `worker-service/linking`, `worker-service/resume`.*
- **D14.** A linking job's checkpoints also state the entity types this
  attempt has finished, in `completedUnits`: when a type's last batch is
  established, a checkpoint names the type as finished, and carries its
  cursor still, as every checkpoint after it does. A finished type's cursor is
  where the type ended: `next` at the length of the text, and its final
  counts. The units of a job of any other motivation are never named as
  finished in a checkpoint. One whose cursor stands at the length of the text
  has nothing left to ask about, and is counted by that cursor as any unit is
  ([U1](#resuming)).
  *Held by `worker-service/linking`, `worker-service/tagging`, `worker-service/resume`.*
- **D15.** A `mark` job's result is its counts. `found` is the proposals the
  model made; `errors`, the proposals that made no annotation, stated only when
  there are any: those whose text is nowhere in the resource and, in a linking
  job, those of another entity type than the one asked for
  ([K4](#the-five-kinds-of-mark-job)). How many annotations were made is no
  part of it: the record says that. A tagging job adds `byCategory`, the
  annotations committed for each category that has any. The counts are the
  whole job's, over every attempt: a unit an earlier attempt finished, or left
  partway, is counted by its cursor ([U1 and U2](#resuming)).
  *Held by `worker-service/highlighting`, `worker-service/tagging`, `worker-service/linking`, `worker-service/resume`.*

### Progress

- **D16.** A job reports where it stands with `job:report-progress`
  ([WORKER-CONTRACT L2](./WORKER-CONTRACT.md#the-attempt)): a `percentage`,
  and a `message` that is a code with its values, never a sentence. The
  service does not wait for the gateway to take a report before it goes on
  with the job's work, so the order in which reports and the messages around
  them arrive is not fixed; what is fixed is which reports are made, and how
  many times. It does wait for every report it has made to be taken before
  it ends the job, so none arrives after the end. A report the gateway refuses is not made again, and fails nothing.
  *Held by `worker-service/highlighting`.*
- **D17.** A highlighting, commenting or assessing job reports `loading` at
  10 and `analyzing` at 30; after each piece, `creating-annotations` at 60
  with the count of annotations made so far, and, when text remains, `analyzing` at `30
  + round(30 × next / length)`, the cursor's `next` over the text's length,
  both in code points; and at the end `complete-created` at 100 with the count
  and the motivation.
  *Held by `worker-service/highlighting`, `worker-service/chunks`, `worker-service/commenting`, `worker-service/assessing`, `worker-service/code_points`.*
- **D18.** A linking job reports `loading` at 10, and then
  `detecting-entities`, naming the entity type, at `20 + round(60 × finished /
  types)`: when a type is begun; for each piece, when its mentions have been
  counted and when its batch is established, and, when text remains, once more
  before the next piece is asked about; and when the type is finished. Each
  states the type it is on (`current`), the types finished and their number
  (`processed`, `total`, `completedItems` with each type's `foundCount` and
  `persistedCount`), and the job's `entitiesFound`, `entitiesEmitted` and,
  once any count has been made, `entitiesExpected`. It ends with
  `complete-created` at 100. The types are every entity type of the job, and the
  finished are those of every attempt: `total` is of the
  whole job, and a type an earlier attempt finished is among the finished
  from the first report, in `processed`, `completedItems`, `entitiesFound` and
  `entitiesEmitted` ([U2](#resuming)). A job that was asked to stop
  and has stopped reports no boundary ([Q5](#cancellation)).
  *Held by `worker-service/linking`, `worker-service/resume`.*
- **D19.** A tagging job reports `loading` at 10 and `analyzing-tags` at 30;
  for each category, `analyzing-tags` at `30 + round(30 × index / categories)`
  with the category, its index and the categories finished; after each piece,
  `creating-tag-annotations` at 60 with the count of annotations made so far,
  and, when text remains, `analyzing-tags` again, at `30 + round(30 × (index +
  next / length) / categories)`, the cursor's `next` over the text's length,
  both in code points, with the category, its index and the categories
  finished as before; and at the end `complete-created` at 100. A job that
  was asked to stop and has stopped reports no boundary ([Q5](#cancellation)).
  *Held by `worker-service/tagging`.*

## The five kinds of mark job

The prompt each kind sends is stated, as the text sent, with the job that asks
it and each request it is sent in, in
[`definitions/tables/worker/prompt_cases.ml`](../definitions/tables/worker/prompt_cases.ml); what each answer
is asked in is
[`definitions/tables/worker/answer_formats.ml`](../definitions/tables/worker/answer_formats.ml): the element
of the array a detection asks for, by its motivation. A job's `sourceLanguage`
is said in the prompt by its English name; so is the `language` its text is to
be written in, unless that is English. A tag that is not the language's code alone
is said after the name, as it was stated: `pt-BR` is `Portuguese (pt-BR)`. A tag names
English whatever more it says, so a job that is to write in `en-US` is told nothing of it:
[`definitions/tables/locales/tag_cases.ml`](../definitions/tables/locales/tag_cases.ml)
states which language a tag names. One that names none there is said in the name's place.

- **K1.** A **highlighting** job asks for an array of its motivation's
  element. Its prompt follows the job's `instructions` and `density` when it
  has `instructions`, and asks for what is important in the text when it has
  none. A highlight has no body.
  *Held by `worker-service/highlighting`, `worker-service/prompts`.*
- **K2.** A **commenting** job asks for an array of its motivation's element.
  Its prompt follows the job's `instructions`, `tone` and `density`, or asks
  for comments that explain. A proposal whose comment is blank is no proposal.
  A comment's body is a list of one `TextualBody`: the comment as `value`,
  `purpose` `commenting`, `format` `text/plain`, and `language` the job's, or
  `en` when it has none.
  *Held by `worker-service/commenting`, `worker-service/prompts`.*
- **K3.** An **assessing** job asks for an array of its motivation's element.
  Its prompt follows the job's `instructions`, `tone` and `density`, or asks
  for assessments that evaluate. A proposal whose assessment is blank is no
  proposal. An assessment's body is one `TextualBody`, not a list: the
  assessment as `value`, `purpose` `assessing`, `format` `text/plain`, and
  `language` as for a comment.
  *Held by `worker-service/assessing`, `worker-service/prompts`.*
- **K4.** A **linking** job takes its entity types one at a time, in the job's
order, on an Ollama model, and four at a time on any other
  ([K8](#the-five-kinds-of-mark-job)). For each piece it makes two
  generations: the extraction, an array of its motivation's element, asking
  for names only unless the job has `includeDescriptiveReferences`; and a
  count of the mentions in the same piece, asked for as structure so that it
  cannot be answered in words: an array of the `count` element, with a
  `num_predict` of 32. The count is the `count` of the answer's one element, a
  whole number of 0 or more. A mention whose `entityType` is not, character
  for character, the type being asked for makes no annotation, is logged,
  `mention-of-another-type`, and is counted in the job's `found` and
  `errors`. A reference's body is a list of one
  `TextualBody`: the entity type as `value`, `purpose` `tagging`, `format`
  `text/plain`, and `language` as for a comment. The service logs each type
  as it begins it, `extraction-asked`, and each extraction's answer,
  `extraction-answered`.
  *Held by `worker-service/linking`, `worker-service/prompts`, and by `images/packages/rust/worker-jobs/tests/jobs/mark/counts.rs`, for what is logged.*
- **K5.** An extraction that found fewer than half of what the count reports
  is taken to have missed mentions. Over a piece that cannot be cut smaller,
  what was found is kept and committed all the same. The service logs the
  piece, `piece-kept`; the job's result counts it in `underReportedPieces`,
  and its reports state, with the entity type among the finished, the pieces
  kept so, what they found and what was counted (`underReported`).
  *Held by `worker-service/linking`, and by `images/packages/rust/worker-jobs/tests/jobs/mark/counts.rs`, for what is logged.*
- **K6.** Over a piece that can be cut smaller, an extraction taken to have
  missed mentions is asked again in halves instead, as a piece whose answer
  was cut off is ([F6](#failures)). A count that fails, or answers no count,
  checks nothing: one cut off, one of no element or of more than one, and
  one whose element has no whole number of 0 or more as its `count` answer
  none. The service logs the first as `count-failed` and the others as
  `count-unanswered`. What its piece found is kept, and the job's result
  counts the piece in `uncheckedPieces`. A job whose provider checks no yield
  has none: those of Anthropic, Google, Ollama, OpenAI and Together each
  check it.
  *Held by `worker-service/linking`, by `images/packages/rust/worker-jobs/tests/jobs/mark/counts.rs`, for what is logged, and, for Google, OpenAI and Together, by the `providers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **K7.** A **tagging** job takes its `categories` one at a time, in the job's
  order, each over the whole text. Its prompt states the schema the dispatcher
  handed over with the job (its `name`, `description` and `domain`) and the
  category (its name, `description` and `examples`), and asks for an array of
  its motivation's element. A tag's body is a list of two `TextualBody`: the
  category as `value`, `purpose` `tagging`, `format` `text/plain` and
  `language` as for a comment; and the schema's `id` as `value`, `purpose`
  `classifying` and `format` `text/plain`.
  *Held by `worker-service/tagging`, `worker-service/prompts`.*
- **K8.** On an engine of any provider but Ollama a linking job has up to four
  of its entity types with the model at once: the job's first four, and each
  of the others when one before it is finished. Each type is done as
  [K4](#the-five-kinds-of-mark-job) says, its count a generation that asks for
  the count's element and a length of 32. So what the job asks its model,
  commits and checkpoints comes in no fixed order across its types.
  *Held by `worker-service/on_anthropic`, and, for the other providers, by the `providers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*

## Declines

An error a job fails with that is the service's own is in the words
[`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml) states under `errors`, by
the name each clause gives it.

A job the service will not do ends one of two ways. A resource with nothing to
read is **declined**: the job completes, and its result says why. A resource
that can never be read, and a job the service cannot run, **fail** as
deterministic, so that no attempt is spent on them again.

- **N1.** A `mark` job on a text that is empty, or nothing but white space,
  completes with the result `{"declined": true, "reason": "empty"}`. Nothing
  is asked of the model, nothing is committed, and no progress is reported.
  *Held by `worker-service/declines`, `worker-service/on_pdf`.*
- **N2.** A `mark` job on a PDF whose anchored text says why there is no text
  (`declined`) completes declined, with the reason it gives: `encrypted`,
  `corrupt`, `no-text-layer`, `too-large` or `language-not-taken`.
  *Held by `worker-service/on_pdf`.*
- **N3.** A `mark` job on a resource whose media type has no text fails as
  deterministic, `unextractable`. No bytes are read.
  *Held by `worker-service/declines`.*
- **N4.** A `mark` job on a PDF that has no text read from its bytes
  (`not-yet`) asks the queue for its jobs, `job:list-requested`: the open ones, and those that
  ended within the day.
  - Where the queue has such a job wait for one of them
    ([JOBS.md](JOBS.md#what-a-claim-passes-over)), it gives the job back:
    `released`. The job has spent no retry, and is given out again when that one
    is open no longer.
  - Where there is none to wait for, it asks for the text once more, and goes
    on if it is there by now.
  - Otherwise it fails, with no class, so that a later attempt may find one:
    `text-not-made`, with the `error` of the job for that text that ended last,
    where that one failed, and `text-not-yet` otherwise.

  *Held by `worker-service/on_pdf`.*
- **N5.** A `mark` job on a resource whose display was a PDF by the
  description the job read, and has no derived text by the time it asks for it
  (`no-map`), fails with no class, `display-changed`, so that a later attempt
  reads the resource as it has become.
  *Held by `worker-service/on_pdf`.*
- **N6.** A job its engine's filters do not take, handed over all the same,
  fails as deterministic, `not-served`. Nothing is read for
  it.
  *Held by `worker-service/declines`.*
- **N7.** A tagging job handed over without the schema its `schemaId` names
  fails as deterministic, `no-processor`.
  *Held by `worker-service/declines`.*
- **N8.** A `mark` job on a resource the record does not have, or a job to give
  such a one its text, fails with no class, with the record's own message as its
  error.
  *Held by `worker-service/declines`, and by `worker-service/text`, for its text.*

## Failures

- **F1.** Anything that stops a job's work ends it as `failed`
  ([WORKER-CONTRACT L3](./WORKER-CONTRACT.md#the-attempt)): the error as
  text, and the failure's class when the service knows one. The class is
  `transient`, `deterministic` or `withheld`, as
  [`definitions/tables/worker/failure_class_cases.ml`](../definitions/tables/worker/failure_class_cases.ml)
  gives each failure its own, and a failure the table gives none has no
  class. The service logs each failure, `job-failed`, one that stopped only
  the ending of a job among them. An end the dispatcher refuses, or that nobody
  answered before the stream closed, is logged too, `failure-unsent`.
  *Held by `worker-service/failures`, and by `images/packages/rust/worker-agent/src/tests/held_job.rs`, for what is logged.*
- **F2.** A failure carries the checkpoint the job last stated
  ([D13 and D14](#committing-and-where-a-job-stands)): the cursor of each
  unit the job has begun, in `unitCursors`, a finished type's among them, and
  the entity types this attempt of a linking job finished, in
  `completedUnits`. A job that had established nothing on this attempt carries
  neither.
  *Held by `worker-service/failures`.*
- **F3.** A generation the provider refuses fails the job in the class its
  status gives, as
  [`definitions/tables/worker/failure_class_cases.ml`](../definitions/tables/worker/failure_class_cases.ml)
  states it: transient for a status the job rule retries (408, 409, 429, and
  every status from 500 up), and deterministic for any other status of 400 or
  more. The error says what the provider said, its status and its body's
  words: `refused`. On an Ollama engine the request is not made again within
  the attempt; on an engine of any other provider it may be
  ([F10](#failures)), and the job fails by the last answer. A generation that
  fails with no status has no class: a connection that ends with no whole
  answer, `generation-unanswered`, and one the provider says failed,
  `generation-failed` ([F15](#failures)).
  *Held by `worker-service/failures`, `worker-service/on_anthropic`, and by the `answers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **F4.** An answer that cannot be read, from a model that finished, has no
  class, `unreadable`: one that is not JSON, one that is JSON and not an array,
  and one with nothing in it. So has an answer given whole, and not as a stream
  ([Y9](#generation)), whose body is not a JSON object: its detail is
  `not-an-object`, and its `{stopReason}` is `unknown`. So has an answer that
  holds more than the one asked for, `several`, and an OpenAI engine's that is
  JSON and not the object asked for, `no-elements` ([D24](#the-request)). The
  job fails so only once smaller pieces have been asked about as
  [F7](#failures) says: over a text that fits one piece, the text, the first of
  its halves, and the first half of that, three requests in all. An answer with
  nothing in it cannot be read whatever was asked for: a `yield` job whose
  model answers nothing fails so, and uploads nothing. A stream with no message
  in it never came whole, and is none of these ([F10](#failures)).
  *Held by `worker-service/failures`, `worker-service/yield`, `worker-service/on_anthropic`, and by the `answers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **F5.** An answer the model was cut off in (Ollama's `done_reason`
  `length`, Anthropic's `stop_reason` `max_tokens`, and what
  [D27](#the-request) says is `max_tokens`) is not used, whatever it
  carried. Over a piece that cannot be cut smaller the same request is made a
  second time, and no more; cut off again, the job fails as deterministic.
  The service logs the second asking, `piece-asked-again`.
  *Held by `worker-service/failures`, `worker-service/on_anthropic`, and by `images/packages/rust/worker-jobs/tests/chunk_plan.rs`, for what is logged.*
- **F6.** A piece that can be cut smaller is asked again in halves when its
  answer is cut off: pieces of half the piece's own size, its tokens halved
  and rounded down, cut as [D4](#pieces) cuts them, each asked in turn, and
  what they find taken together as the one piece's. Its own size, and never
  the size it was cut at, which a piece can be far shorter than: a cut is
  moved back to a break, and the last piece of a text ends where the text does.
  The batch and the cursor are the piece's, and the cursor states the size
  the piece was first cut at. A half is halved in its turn for as long as the
  half of it is over 128 tokens. The piece after one that was halved is cut at
  the smallest size at which a piece of it came back and was kept. The halves
  of one piece are all cut at one size, a short last half among them,
  whatever its own length. The piece after one asked a second time whole
  ([F5](#failures)), or kept as it was, is cut at the size that one was cut
  at. No piece is cut under the size [D7](#pieces) never goes under. The
  service logs each piece it halves, `piece-halved`.
  *Held by `worker-service/halved`, and by `images/packages/rust/worker-jobs/tests/chunk_plan.rs`, for what is logged.*
- **F7.** A piece whose answer cannot be read, or is not had in time, is
  asked again in halves as [F6](#failures) says: one unreadable for a reason
  the provider does not state for as long as one cut off is, and any other
  twice at most, and only while the piece has a half: a piece of one token
  has none.
  *Held by `worker-service/failures`.*
- **F8.** A commit the record refuses fails the job with the record's reason,
  with no class, and the unit's cursor is not said
  ([WORKER-CONTRACT A5](./WORKER-CONTRACT.md#committing-annotations)). So does
  a commit that ends with no answer of the record's, with the failure it ended
  with, in the class its status gives when it has one: the batch may be on the
  record all the same, and an attempt that comes after makes the piece again.
  *Held by `worker-service/failures`, for a commit the record refuses.*
- **F9.** A generation is given `inferenceTimeoutMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)).
  One not answered by then is ended, which the service logs,
  `generation-out-of-time`, and when no smaller piece is to be asked for
  instead ([F6](#failures)) the job fails as transient. While a job
  awaits a generation, it says its last report again every
  `inferenceHeartbeatMs`. On an engine of any provider but Ollama the time is
  of every asking of the one generation ([F10](#failures)) and of the waits
  between them. On a Google, an OpenAI or a Together engine nothing shorter
  bounds an answer; a connection not made within ten seconds has ended
  unanswered, and so has a request that learns a model's limits whose provider
  says nothing for a minute.
  *Held by `worker-service/highlighting` and `worker-service/yield`, for the report; by `images/packages/rust/worker-jobs/tests/inference_call.rs`, on a clock it moves, for the time and for what is logged; and by the `providers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), for the ten seconds and the minute.*
- **F10.** An engine of any provider but Ollama asks again, within the attempt,
  for a request its provider refused with 408, 409, 429 or a status of 500 or
  more, and for one whose connection ended unanswered: the same request, twice
  more at most, three askings in all. This is so of every request it makes: a
  generation, and the one that learns a model's limits ([M5, M6 and
  M8](#limits)). A request answered on a later asking is answered, and nothing
  is said of the refusals before it. One refused or ended all three times fails
  as [F3](#failures) says of a generation, and as [F14](#failures) says of a
  request that learns a model's limits. A request refused with any other status
  is not made again, and neither is one whose refusal says to wait longer than
  two minutes ([F11](#failures)). Nor is one whose answer is a stream
  ([Y9](#generation)) that has begun: the provider has answered, and may have
  written most of it. Where it ends before its message does, or with no message
  in it, or holds an event that is not JSON, it fails as a connection that ends
  unanswered does, `generation-unanswered`. Where the provider reports an error
  in it, [F15](#failures) says how it fails.
  *Held by `worker-service/on_anthropic`, and by the `askings` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **F11.** Before it asks again such an engine waits: as long as the refusal
  says, when it says and that is two minutes or less; and otherwise at least
  three eighths of a second before the second asking and at least three
  quarters before the third. A refusal says how long by its `retry-after-ms`,
  in milliseconds, or by its `retry-after`, in seconds or as a date, where a
  date gone by is a wait of none. Google's says it in its body: where neither
  header is there, by the `retryDelay`, in seconds with an `s` after them, of
  the `google.rpc.RetryInfo` among its `error.details`. One that says longer
  than two minutes is not waited, and the request is not made again: the job
  fails by that refusal at once, as [F3](#failures) says of a generation and
  [F14](#failures) of a request that learns a model's limits, and its error
  says, beside what the provider said, the wait it stated, as the refusal
  stated it: `wait-stated`. Nothing else of a refusal is heard, an
  `x-should-retry` among it.
  *Held as [F10](#failures) is.*
- **F12.** An answer the provider withheld is not used, whatever it carried:
  no annotation is made from it and no document is kept of it. The job fails
  as withheld, a class of its own, so that its failure reads as the provider's
  choice and not as the job breaking. Its error, `withheld`, says that the
  answer was withheld, the provider's word for why, and what else it said of
  it, in the words of the `stopDetails` rows.
  - Anthropic withholds with a `stop_reason` of `refusal`, and says why in
    `stop_details.category` and `stop_details.explanation`, either of which
    may be null.
  - Google withholds with a `promptFeedback.blockReason`, of the prompt, and
    otherwise with a `finishReason` of `SAFETY`, `RECITATION`, `LANGUAGE`,
    `BLOCKLIST`, `PROHIBITED_CONTENT`, `SPII`, `ESCALATION` or
    `PUP_LIMITED_DISABLED`, and says why in `finishMessage`.
  - OpenAI withholds with a part of `type` `refusal` in the place of the text,
    with a `status` of `incomplete` for the reason `content_filter`, and with
    a `status` of `failed` whose `error.code` is `invalid_prompt`,
    `bio_policy`, `misalignment_policy_violation` or
    `image_content_policy_violation`.
  - Ollama and Together have no such answer.

  The request is
  not made again, and neither is the job tried again, whatever budget it has
  left ([JOBS.md § Retries](./JOBS.md#retries)).
  *Held by `worker-service/on_anthropic`, and by the `answers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **F13.** A job that needs an array of objects from a model not known to hold
  a reply to a schema fails as deterministic, with no generation asked for: no
  attempt changes what is known of the model. Its error names the model. On an
  Anthropic engine that is a model that does not report
  `capabilities.structured_outputs.supported` as `true` ([D20](#the-request)),
  `no-structured-outputs`; on a Google, an OpenAI or a Together engine, one
  the model catalogue does not say it of, `catalogue-no-structured-outputs`;
  an Ollama engine refuses no model. Every `mark` job needs such an array. A
  `yield` job needs none, and is done on such a model all the same.
  *Held by `worker-service/on_anthropic`, and by the `requests` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **F14.** A job whose engine cannot learn its model's limits ([M2, M5, M6 and
  M8](#limits)) fails with no generation asked for. When the provider refused
  a request that learns them with a status, the job fails in the class that
  status gives, as a refused generation does ([F3](#failures)): a wrong key,
  refused with 401, fails the job as deterministic, and a provider that is
  overloaded, refusing with 503, as transient. The error says what was being
  learned, the status and what the provider said (`limits-refused`), and a
  wait the refusal stated that was not waited ([F11](#failures)). When no
  status refused it the failure has no class: a connection that ends with no
  whole answer, on every asking it is given ([F10](#failures)),
  `limits-unanswered`, and an answer that does not state the limits,
  `limits-unstated`. What could not be learned is not kept ([M3](#limits)),
  and the next job asks again.
  *Held by `worker-service/failures`, `worker-service/on_anthropic`, by `images/packages/rust/inference-drivers/tests/anthropic/limits.rs`, for an Anthropic engine's `limits-unanswered` and `limits-unstated`, and by the `limits` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **F15.** A generation an OpenAI engine's provider answers with a `status` of
  `failed`, for any code [F12](#failures) does not name, fails the job with no
  class, `generation-failed`, which says the code, or `unknown` where none is
  stated, and the provider's words. So does one whose provider reports an error
  within the stream an Anthropic engine's answer is ([Y9](#generation)), an
  event of the type `error`: the code is its `error.type`, and the words are
  its `error.message`. The request is not made again within the attempt.
  *Held by `worker-service/on_anthropic`, for a stream, and by the `answers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), which each implementation's own tests run.*
- **F16.** While a commit of a job's annotations waits for the record
  ([WORKER-CONTRACT A5](./WORKER-CONTRACT.md#committing-annotations)), the job
  says its last report again every `inferenceHeartbeatMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)),
  as it does while it awaits a generation ([F9](#failures)). So the job is not
  taken for one that stalls ([P4](#stopping)), and whoever looks at it sees that
  somebody is at it.
  *Held by `worker-service/yield`, for a `yield` job.*

## Resuming

- **U1.** A job claimed with a cursor for a unit
  ([WORKER-CONTRACT R2](./WORKER-CONTRACT.md#the-claimed-job)) takes that
  unit up at the cursor's `next`: nothing before it is asked about again. Its
  first piece is cut at seven tenths of the cursor's `size`, held within the
  bounds of [D7](#pieces). The unit's counts begin at the cursor's, so the
  job's result and its progress are the whole text's. A unit whose cursor
  stands at the length of the text has nothing left: no piece of it is asked
  about, and it is counted by its cursor. A linking job names such an entity
  type finished when it comes to it, in a checkpoint that carries that cursor
  ([D14](#committing-and-where-a-job-stands)).
  *Held by `worker-service/resume`.*
- **U2.** A linking job claimed with finished entity types does not do them
  again: it asks only for the others, and counts every type. A finished type
  is counted by the cursor the claimed job holds for it: its `found`,
  `emitted` and `errors` are in the job's result, and in `entitiesFound` and
  `entitiesEmitted` from the first report. The type is among the finished
  from the first report: in `processed`, and in `completedItems`, ahead of the
  types this attempt finishes and in the job's order, with its cursor's
  `found` and `emitted` as its `foundCount` and `persistedCount`. A finished
  type the job holds no cursor for is not done again either, and counts
  nothing: it is in `processed`, it is not in `completedItems`, and it adds
  nothing to the job's counts. What a cursor does not carry is this attempt's
  alone: `entitiesExpected`, a type's `underReported` and the result's
  `underReportedPieces` ([K5](#the-five-kinds-of-mark-job)) are of the pieces
  this attempt asked about.
  *Held by `worker-service/resume`.*
- **U3.** Everything a resumed job says states its attempt, the claimed job's
  `attempt`.
  *Held by `worker-service/resume`.*

## Cancellation

Every job stops when somebody has asked for it to be stopped, which the job
says ([WORKER-CONTRACT X2](./WORKER-CONTRACT.md#following-the-job-it-holds)): at
its next stopping place, and not at once. It is then ended as `released`, and
is cancelled ([JOBS.md § Cancellation](./JOBS.md#cancellation)). A job that is
done by the time it hears of it is `completed`.

- **Q1.** A `mark` job, of any motivation, stops after the piece it is on.
  That piece's batch is committed and checkpointed as any piece's is
  ([D13](#committing-and-where-a-job-stands), and
  [D14](#committing-and-where-a-job-stands) where it is the last piece of a
  linking job's entity type); no other piece is asked about; and the job is
  `released`. A job that is on no piece when it hears of the stop asks about
  none.
  *Held by `worker-service/cancel`.*
- **Q2.** The end names, in `completedUnits`, the units the job had
  finished, and states none when it had finished none. A unit it was partway
  through is not named, and neither is an entity type a linking job was
  claimed with as finished. A job that hears of the stop on the last piece of
  its last unit has nothing left to stop: it is `completed`.
  *Held by `worker-service/cancel`.*
- **Q3.** A job that makes a resource stops before it uploads. When it has heard
  of the stop by the time its model has answered, a repair's
  answer ([Y12](#to-pdf)) as any other, nothing is uploaded, nothing is
  committed, and the job is `released`. Once the upload has
  been sent the job runs to its end and is `completed`.
  *Held by `worker-service/cancel`, `worker-service/yield_pdf`.*
- **Q4.** A stop does not interrupt a generation that is under way:
  the request to the provider is not ended, and the job stops at the next of
  the places above. So a job that was asked to stop holds its engine, and its
  provider goes on working on an answer nobody will use, until the model
  answers or the bound of [F9](#failures) ends the request. A stop can take
  that long to take effect, and so the service logs it as it hears of it,
  `cancel-requested`.
  *Held by `worker-service/cancel`, `worker-service/on_anthropic`, and by `images/packages/rust/worker-agent/src/tests/held_job.rs`, for what is logged.*
- **Q5.** A job that stopped reports no completion: no `complete-created` and no
  `complete-generated`. Once it has stopped it makes no progress report at
  all: a `mark` job, none after the checkpoint of the piece it stopped on; a
  job that makes a resource, none after its model has answered; one that gives
  a resource its text, none after the page it stopped on.
  *Held by `worker-service/cancel`.*
- **Q6.** A job that gives a resource its text stops after the page it is reading,
  and one that has not begun to read a page reads none. Nothing is added, and the
  job is `released`, with no unit named. Once the text has been
  sent the job runs to its end and is `completed`.
  *Held by `worker-service/text`.*

## A process for each document

A document is somebody else's, or is what a model wrote, and what opens it can be
broken by it, kept busy by it without end, or taken over by it. So the service opens
a PDF, reads the pixels of an image and compiles a source in a process of its own
each time ([W5](#giving-a-resource-its-text), [Y11](#to-pdf)). What this section says
is true of every such process, whatever its program. The clause that starts one says
what is its own: what it is asked, how long it has, and what a bad end comes to for
the job.

- **S1.** Whatever a document has in it, and whatever it does to its process, the
  service goes on, and so does every other job it holds, at every knowledge base it
  serves. What is lost is that one reading, or that one compile. A service that ends
  and is started again does not meet this, however soon it is back: every job it held
  was cut off. While a process runs, the service goes on with everything else it does.
  *Held by `worker-service/bad_document`, for the process that reads the pixels and for the compiler; and by an implementation's own tests, for the one that opens the PDF.*
- **S2.** A process is started for one document, or for a part of one, in a directory
  made for it and removed however it ends. It is given no variable of the service's
  environment, and nothing the service holds open but what it is asked and answers by.
  It is ended when nobody waits for its answer any longer. Whatever it started itself
  ends with it.
  *Held by `worker-service/text`, for the variables, and by `worker-service/bad_document`, for what it started. That the directory is removed, and that nothing else is held open, are held by no case.*
- **S3.** A process has three limits, and is ended when it passes one. What it started
  itself counts with it.
  - **Time,** which is for the clause that starts it to say.
  - **Memory.** What these processes take, all that run at once, leaves the service what
    it needs to go on with every job it holds. It is not enough to count what each
    process has as its own: what it shares, and what it keeps in a file that is held in
    memory, count too. Where the system runs out of memory all the same, it ends one of
    these processes, and not the service.
  - **What it writes:** its answer, what it says of its errors, and the files in its
    directory. The service takes no more of these than the limit.

  How much memory a process has, and how much it may write, is the service's to
  choose, by what it is asked and by where the service runs. So is how many run at
  once: one may wait until another has ended, whatever job or knowledge base either is
  for. The time it waits is no part of its own, nor of its document's
  ([W6](#giving-a-resource-its-text)).
  *Held by `worker-service/bad_document`, for the process that reads the pixels, and for the compiler's memory. That the system ends the process and not the service, and what the files in its directory come to, are held by no case.*
- **S4.** An answer is as much a stranger's as the document is. The service holds it to
  its form before it uses any of it, and takes no number in it at its word: neither how
  many there are of a thing, nor how large one is. An answer that is not of its form,
  or is over its limit, is one that was never whole. What the service holds of a
  document's answers at once has a limit as well: a page of a few kilobytes can place
  one large image a thousand times over. For its text, [W4](#giving-a-resource-its-text)
  has that limit.
  *Held by `worker-service/bad_document`, for the process that reads the pixels.*

## Generation

A `yield` job whose `yields` is `resource` makes one. Its params are a
[`GenerationJobParams`](../definitions/schemas/components/schemas/generation_job_params.ml):
what to write, where to store it, and the context gathered for it, which is
focused on a resource or on an annotation.

- **Y1.** A job for an `outputMediaType` the [media-type
  registry](../definitions/tables/media_types/registry.ml) does not mark
  `generatable` fails as deterministic, `unsupported-output`, before anything
  is asked of the model. With none stated, the job writes `text/markdown`.
  *Held by `worker-service/yield`.*
- **Y2.** A generation to a text format is one request, which asks for no
  array of objects. Its temperature is the job's, or `0.7`, and its length the
  job's `maxTokens`, or `generationTokensCount` in
  [`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml). The prompt is made of the
  job's `title`, `task`, `prompt`, `entityTypes`, languages, `structure` and
  `cite`, and of its context. A `task` and a `structure` that are none
  [`definitions/tables/worker/generation_choices.ml`](../definitions/tables/worker/generation_choices.ml)
  lists are put in it as they are written, and the service logs each,
  `task-unknown` and `structure-unknown`; an empty `structure` asks for
  none. On an Ollama engine the request is
  [D1](#the-request)'s with no `format`: the length is `num_predict`, and
  `num_ctx` is as [D3](#the-request) works it out. There a job whose prompt
  and length are together over the model's `contextTokens`, in tokens as
  [D3](#the-request) counts them, fails as deterministic, `over-window`, and
  the generation is not asked for.
  *Held by `worker-service/yield`, `worker-service/prompts`, and by `images/packages/rust/worker-jobs/tests/generation_prompts.rs`, for what is logged.*
- **Y3.** What the model answers is the document, less the white space at its
  ends and a code fence around it. When the model was cut off
  ([F5](#failures)) the document is kept, and the job says `truncated`.
  *Held by `worker-service/yield`, `worker-service/on_anthropic`.*
- **Y4.** With `cite`, the model is asked to wrap the words of each claim in
  a mark naming its source, `[[<id>: <claim>]]`, the ids of several sources
  separated by commas. A mark is taken out of the document and its claim left
  where it stood, and each of its ids that the context showed makes a
  citation of exactly that claim. A mark without a claim, `[[<id>]]`, is
  replaced by the name the context gave its source, and makes a citation of
  exactly that name. In Markdown, and in the Typst a PDF is compiled from,
  the name's ASCII punctuation is written after a backslash, so that none of
  it is read as markup. Nothing is guessed.
  [`definitions/tables/worker/citation_cases.ml`](../definitions/tables/worker/citation_cases.ml) states
  both. An id the context did not show makes none, and neither does a mark
  without a claim whose source the context named only by its id: it is taken
  out with the spaces and tabs before it. The service logs each citation it
  does not make, by why: `citation-unshown`, `citation-annotation-unshown` and
  `citation-unnamed`.
  *Held by `worker-service/yield`, and by `images/packages/rust/worker-jobs/tests/citation_cases.rs` and `images/packages/rust/worker-jobs/tests/jobs/generation/text.rs`, for what is logged.*
- **Y5.** The document is uploaded to the gateway, `POST /resources`, as the
  job's `title` in `name`, its media type in `format`, at the job's
  `storageUri` as given, with the job's `jobId` and `attempt`, the `instrument` of
  [G6](#the-agent), the job's `resourceId` as `sourceResourceId`, the annotation
  its context is focused on as `sourceAnnotationId`, where it is focused on one,
  and, where the job has them, its `prompt` as `generationPrompt`, its `language` and its
  `entityTypes`. A `storageUri` whose extension is not its media type's is
  used as given all the same, and the service logs it,
  `extension-of-another-format`.
  *Held by `worker-service/yield`, and by `images/packages/rust/worker-jobs/tests/jobs/generation/text.rs`, for what is logged.*
- **Y6.** The service links nothing to what it made: the record does, from the
  annotation the job's context is focused on, or from the resource
  ([ARCHIVIST.md § Resources](./ARCHIVIST.md#resources)). An upload that is
  refused with `409` fails the job as deterministic, with the gateway's words:
  another file is at that place, and stays there. One refused with another
  status fails it in the class that status gives ([F3](#failures)).
  *Held by `worker-service/yield`.*
- **Y7.** The citations are committed on the new resource, as one batch: each
  the annotation of a span, as [D11](#the-annotation) states one, of
  `motivation` `linking`. Its `target` is of `type` `SpecificResource`, with
  the new resource as `source` and the claim as `selector`: a
  `TextPositionSelector` and a `TextQuoteSelector` of its `exact`, with no
  `prefix` and no `suffix`, offsets in the document as uploaded, in code
  points. Its body is of `type` `SpecificResource`, `source` the cited
  resource and `purpose` `linking`. Where the mark named an annotation too,
  `[[<id>/<annotation id>: <claim>]]`, the body has a `selector` as well: that
  of the annotation's `target`, as it is, which is the passage the model was
  shown. The service reads those annotations once the resource is made,
  just before it commits: for a
  PDF, once its claims are found ([Y16](#to-pdf)). It reads each annotation
  that a citation it is to make names, once, `browse:annotation-requested`
  with the cited resource's id, all of them asked together, and each has
  `busRequestTimeoutMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml))
  to be answered. An annotation of a resource as a whole has no `selector` to
  give, and one that is not there, or is not answered for in that time, gives
  none, and the service logs each citation of it, `citation-passage-unread`:
  the citation is made all the same, and names the resource alone. Its `id` is derived as
  [D12](#the-annotation) derives one, from the new resource, its motivation,
  its body, and the claim's `anchor`. Of the citations that come to one `id`,
  as where a claim names one source twice, one is made, and the service logs
  each other, `citation-repeated`.
  *Held by `worker-service/yield`, but for their being asked together, for an annotation not answered for in time, and for a PDF's citations of annotations: that they name their passages, and when those are read.*
- **Y8.** A `yield` job reports `generating-resource` at 5, `creating-resource`
  at 95 and `complete-generated`, with `truncated`, at 100. Its result is
  `truncated`, and what became of the citations the model wrote:
  `citations`, how many were committed, and `citationsDropped`, how many were
  not, for whatever reason ([Y4](#generation), [Y7](#generation),
  [Y13](#to-pdf), [Y15](#to-pdf), [Y16](#to-pdf)). A citation is one id of one
  mark, so the two add up to what the model wrote in the document uploaded.
  Both are 0 without `cite`.
  *Held by `worker-service/yield`, `worker-service/yield_pdf`.*
- **Y9.** On an Anthropic engine the request of [Y2](#generation) is
  [D20](#the-request)'s with no `output_config`: the length is `max_tokens`.
  The generation is asked for whatever the model's ceilings are: a job whose
  prompt and length are together over what the model reads is asked for all
  the same, and what the provider will not take it refuses
  ([F3](#failures)). A length over 21333, which the provider's library
  reckons at over ten minutes of writing, is asked for with `stream: true`,
  and its answer is read from the provider's stream of events: the text is
  the `text_delta`s of its text block, joined, and why the model stopped is
  the `stop_reason` of its `message_delta`. A length of 21333 or less is
  asked for without `stream`, and answered as one message. The job makes the
  same of either. On a Google, an OpenAI or a Together engine the request is
  [D23](#the-request)'s, [D24](#the-request)'s or [D25](#the-request)'s for a
  text, asked for whatever the model's ceilings are too, and never as a
  stream.
  *Held by `worker-service/on_anthropic`, and, for the other providers, by the `requests` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*

### To PDF

For a job whose `outputMediaType` is `application/pdf` the model writes a
source in Typst, and the service compiles it with the `typst` program its
image carries. The clauses above hold of such a job too, but for what these
say otherwise. A message a clause names is a row of
[`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml): an
error's under `errors`, and a logged one's under `logged`.

- **Y10.** The prompt asks for Typst markup, as
  [`definitions/tables/worker/prompt_cases.ml`](../definitions/tables/worker/prompt_cases.ml)'s
  `yield-pdf` states it. The source is what the model answers, as
  [Y3](#generation) reads an answer, with its citation marks taken out as
  [Y4](#generation) says.
  *Held by `worker-service/yield_pdf`.*
- **Y11.** A source is compiled with the creation time `1700000000`, in
  seconds since 1970 (`--creation-timestamp`), whenever it is compiled, so one
  source is one PDF to the last byte. It is compiled alone, in
  [a process of its own](#a-process-for-each-document). A compiler that cannot be started, or that says it compiled and leaves no PDF, fails the
  job, with no class: the source is not at fault, and is not repaired.
  *Held by `worker-service/yield_pdf`, for the time.*
- **Y12.** A source the compiler refuses is handed back to the model to
  repair: one more generation, at the same length and temperature, whose
  prompt is the first's with what the compiler said, whole, and the source it
  refused, its citation marks out, as `yield-pdf-repair` states. The document,
  its citations and `truncated` are then of that answer alone. A job repairs
  twice at most, and logs each, `pdf-repaired`. Where the second repair's
  source is refused too, the job fails, `pdf-uncompiled`. A refused source the
  model was cut off in, a repair's or the first, is not repaired: none
  restores what was never written, and the job fails, `pdf-cut-off`. Neither
  failure has a class. Nothing is uploaded.
  *Held by `worker-service/yield_pdf`.*
- **Y13.** A source that cites is compiled with a mark at the end of each
  claim, and that PDF is the one uploaded. The service asks the compiler where
  each mark landed, of the same marked source: its page, and its point in the
  PDF's own coordinates, from the bottom left of the page. Where the marked
  source does not compile, or the compiler does not say, the PDF uploaded is
  of the source without marks and no citation is made, `citations-unmarked`.
  A mark with no point of its own, as one on a page whose height is not fixed
  has none, makes no citation, `citation-unlanded`. A source that cites
  nothing is compiled without marks.
  *Held by `worker-service/yield_pdf`, but for which of the two PDFs is uploaded.*
- **Y14.** A document of more than `maxGeneratedBytesCount` bytes
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)),
  a PDF's or a text's, is not uploaded: the job fails, `output-too-large`, with no
  class. It is less than what is read of a PDF, so no PDF a job uploads is too large
  for its text.
  *Held by no case.*
- **Y15.** Once the PDF is uploaded,
  the job gives the PDF its text ([Giving a resource its
  text](#giving-a-resource-its-text)), whether or not it has a citation to make.
  It has the PDF's bytes, and reads none. The text cites the job, as whatever the
  job makes does. The citations are then placed by that text, or, where somebody
  else had added one ([W9](#giving-a-resource-its-text)), by the one that is
  there, read as [J2](#what-a-job-reads) reads one. That is the text of the
  content the PDF has when it is read, so the job asks for the PDF's description
  after it, and goes by the text only where the display then has the bytes the
  job uploaded. The job says its last report again every `inferenceHeartbeatMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml))
  meanwhile. Where that leaves the job without a text of its PDF, as when it is
  declined, or could not be made or added, or when somebody else's is no longer to
  be had since the PDF was given other content, a job with a citation to make makes
  none, and logs it, `pdf-text-absent`. The resource exists
  by then, and is whole without its citations and its text: the job completes.
  *Held by `worker-service/yield_pdf`.*
- **Y16.** A claim is looked for in that text by the words the compiler
  rendered: the source's, with no backslash before an ASCII punctuation
  character. Which of the places the words are at is the claim's is as
  [`definitions/tables/annotations/pdf_locate_cases.ml`](../definitions/tables/annotations/pdf_locate_cases.ml)'s
  `claims` and `landing` state: the one where the compiler says the claim
  ended. A claim at no such place makes no citation, `citation-unfound`: a
  citation is never made in the wrong place.
  *Held by `worker-service/yield_pdf`, `definitions/tables/annotations/pdf_locate_cases.ml`.*
- **Y17.** The citations are committed as [Y7](#generation) says, but that
  each is anchored by where its claim is on the page: its `selector` is a
  `FragmentSelector` for each line, as [D10](#anchoring) states them, and then
  a `TextQuoteSelector` with no `prefix` and no `suffix`, whose `exact` is the
  PDF's own text there, a line's end in it as it is. Its `anchor` is of that
  text and that `exact`, in code points.
  *Held by `worker-service/yield_pdf`.*
- **Y18.** The reports are [Y8](#generation)'s, `creating-resource` and
  `complete-generated` after the last compile and before the upload. A repair
  has no report of its own: while it waits for its generation, the job says its
  last one again ([F9](#failures)).
  *Held by `worker-service/yield_pdf`.*
- **Y19.** The compiler has `pdfCompileTimeoutMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml))
  for each run of it: the compile of a source, the compile of one with its
  marks, and the asking where they landed. A run that passes a limit
  ([S3](#a-process-for-each-document)) is ended. That one, and one that ends by
  itself before it has said whether the source compiles, as a compiler does that is
  refused memory, is as one that refused the source. What the compiler said is then a
  `said` row: `compile-timed-out` for the time, and `compile-outgrew` for the rest. The
  source is handed back as [Y12](#to-pdf) says, or, where it was the marked source,
  uploaded without its citations as [Y13](#to-pdf) says.
  *Held by `worker-service/yield_pdf`, for the time, and by `worker-service/bad_document`, for the memory: each for the compile of a source without marks.*
- **Y20.** A source reaches nothing outside the directory it is compiled in.
  The compiler reads no file outside it, gets nothing over the network, and is
  told nothing of the service's environment, where a variable may say
  otherwise. A source that names a file outside its directory, or a package
  to be fetched, is refused, and is repaired as any other is
  ([Y12](#to-pdf)).
  *Held by `worker-service/yield_pdf`.*

## Giving a resource its text

A resource whose text is not its bytes has its text as one of its representations,
its anchored text ([ARCHIVIST.md](./ARCHIVIST.md#the-http-surface)). The media
types whose text is so are the `derived` ones of the [media-type
registry](../definitions/tables/media_types/registry.ml), which is PDF alone. The
service gives a resource its text in one way, and two kinds of `yield` job do so:
one whose `yields` is `anchored-text` does this and nothing else, and one that
makes a PDF does it for the PDF ([Y15](#to-pdf)). No model is asked. A clause that
says "the job" is about both, and one that says "a job for a text" about the first
alone.

- **W1.** The params of a job for a text are an
  [`AnchoredTextJobParams`](../definitions/schemas/components/schemas/anchored_text_job_params.ml),
  and its resource is the job's `resourceId`. It ends in one of three ways: with
  the text added, with a decline added, or with nothing added and the reason
  ([W10](#giving-a-resource-its-text)).
- **W2.** A job for a text is about the content that its resource's display has when
  a worker reads it, whatever that was when the job was asked for. The job reads the
  resource's description first, as [J1](#what-a-job-reads) has a `mark` job read one.
  Where that leaves nothing to do, no bytes are read and the job completes, with the
  first of these that holds: `other-media-type`, where the resource has no display, or
  its media type is not the job's `mediaType`; and
  `already-there`, where the resource has an anchored text of the display's bytes (its
  `contentChecksum` is theirs) that is not the one the job's `replaces` names.
  *Held by `worker-service/text`.*
- **W3.** It then reads the display's bytes from the gateway (`GET
  /resources/{id}`, under the agent's token). Where their checksum is not the
  one the description gives the display, it reads the description again, once, and
  goes by that one, as [W2](#giving-a-resource-its-text) says. Where their checksum
  is not the display's by now either, it completes, `content-unrecorded`: the file holds
  bytes that the record doesn't say it has, as one saved in place does until
  [`yield:update`](./ARCHIVIST.md#resources) has recorded it, and a text belongs to a
  content of the record. A job that has its
  bytes goes on to its end, whatever content the resource is given meanwhile: the
  text is that of the bytes it was read from. A display of more than `largestPdfBytes` bytes
  ([`definitions/tables/worker/extraction_cases.ml`](../definitions/tables/worker/extraction_cases.ml))
  is read through for its checksum, with none of it held. Where that is the display's,
  it is declined as `too-large`.
  *Held by `worker-service/text`, but for a display that is too large.*
- **W4.** What a PDF's text is, or why it has none, is
  [`definitions/tables/worker/extraction_cases.ml`](../definitions/tables/worker/extraction_cases.ml)'s
  to say, document by document, and the outcome is a
  [`PageAnchoredText`](../definitions/schemas/components/schemas/page_anchored_text.ml).
  A document with a text layer of its own is read from that layer, run by run,
  each with its place on its page. A scan is read from its pixels: each page's
  images are taken out and read by OCR, and each word is placed on the page by
  the place of the image it was read from. Between two words of a line that OCR read,
  the text has a space where the image has one, and nothing where it has none: Chinese,
  Japanese and Thai are written with no space between words, and an engine may hand
  over a single character as a word. A document with pages of each kind is
  read both ways, and names the pages nothing was read from. A page that is a
  grid of cells is written as rows, each row's cells on one line in their order.
  A filled form's values are part of its text. A document that cannot be parsed
  is declined as `corrupt`, an encrypted one as `encrypted`, and a scan in which
  nothing can be read as `no-text-layer`. One whose text has more than
  `largestTextWords` words, or more than `largestTextCharacters` characters, is declined
  as `too-large`, since the text and the place of each word are held until it is whole.
  A word is one that the `lines` of the text have a place for, and the document need not
  be read past either number. Both are counted as the pages are read. So a page with so
  much on it that the process which opens it ends first is not counted, and the job ends
  as [W6](#giving-a-resource-its-text) says. The outcome says how the text was
  got, and of a text read by OCR how sure the engine was.

  An image is read in the language its resource is in. That is the one named by the
  `language` of the resource's display, a tag, which is read as
  [`definitions/tables/locales/tag_cases.ml`](../definitions/tables/locales/tag_cases.ml)
  says, with Chinese in traditional characters told from other Chinese. Where the
  display states no language, or an empty one, it is English. Where the service's OCR
  engine has no data for the language, no image is read, and none is read in another language in its
  place: a document that is nothing but scans is declined as `language-not-taken`, and one
  that has pages with text of their own keeps that text, and names the scanned pages
  among those nothing was read from. A page that has text of its own is read whatever
  the language.
  *Held by `definitions/tables/worker/extraction_cases.ml`, every case of which an implementation's own tests run, and by `worker-service/text`, for a text layer, a scan, one in German and three of the declines. That a text of too many words is declined is held by no case, nor is where OCR finds a space.*
- **W5.** Somebody else's file is opened in [a process of its own](#a-process-for-each-document). One process
  opens the PDF, with what the service brings for that. Another reads the pixels of an
  image: it is `tesseract`, found on the service's `PATH`. How many times either is
  started for one document is the service's to choose. Both can read none of the
  service's keys, neither where the service holds them nor where what started it does,
  and can open no connection and send nothing. So a file that takes its process over
  finds no key, and can tell nobody anything. How that is done is the service's to
  choose.
  *Held by `worker-service/text`, for the process that reads the pixels and what the service itself holds; and by an implementation's own tests, for the one that opens the PDF, and for what started the service.*
- **W6.** A process has `readerTimeoutMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml))
  for what it is asked of one page, or for one image. So a page of many images may take
  far longer, and it is the document's own limit that ends it. A process that ends
  before its answer is whole, by itself or for passing a limit
  ([S3](#a-process-for-each-document)), is started once more, which the service logs,
  `reader-ended`.
  When the one that opens the PDF ends so again, the job adds nothing, and one for a
  text fails, `reader-ended-again`, with no class. It adds no decline: a process also
  ends for want of memory or of time, which says nothing of the document, and a decline
  would stand as the document's text. When the one that reads the pixels ends so again,
  that image is one nothing was read from, and where nothing was read from the rest of
  the document either, the job ends as when the other process has, and not as
  `no-text-layer`. A process that cannot be started says nothing of the document either: the job adds nothing, and one
  for a text fails, `reader-unstarted`, with no class.

  A document has a limit on its time as a whole too, or one of a thousand pages, each
  of which takes all it may, would hold up every other for days. It is never less than
  one process may take, twice, and grows with the number of pages and with the size of
  the images that are read, so that a long scan is read to its end. How much a page
  adds, and how much an image, is the service's to choose.
  When the limit is passed, what still runs for the document is ended, and nothing is
  added: a job for a text fails, `document-overdue`, with no class.
  *Held by `worker-service/bad_document`, for the process that reads the pixels, where the document has nothing else to read.*
- **W7.** The service has one image read at a time, whatever the number of its
  knowledge bases and of the jobs it holds, since what bounds it is memory.
  *Held by no case.*
- **W8.** The text, or the decline, is added at the gateway's `POST
  /resources/{id}/representations`, under the agent's token
  ([ARCHIVIST.md](./ARCHIVIST.md#the-http-surface)). The upload's `jobId` and `attempt` are the
  job's. Its `contentChecksum` is that of the bytes that were read. Its `replaces` is
  the checksum of the anchored text the resource had by the description it goes by,
  where it had one, whatever the job's own `replaces` names; a PDF the job has just
  made has none. Its `instrument` is what the
  text was read with: the program that opened the PDF, and the OCR engine where
  that read an image of it, each by its `name` and its `version`. The version of the
  OCR engine names the language data the text was read with too, so two texts read with
  different data state different versions. A job for a
  text states both programs, whichever it comes to use, on the `job:settle`
  that ends it, and names no language data there: the OCR engine's version is the
  program's alone, the same for every job. A job that made the PDF
  states its own instrument there, as [G6](#the-agent) says.
  *Held by `worker-service/text`, `worker-service/yield_pdf`.*
- **W9.** An addition can come too late: somebody else added a text of the same
  bytes while this one was being read. That one is refused with `409`, and the
  text that is there stands, whoever added it: the service adds nothing more, and
  a job for a text completes, `already-there`. An addition does not come too late
  for the resource's content: a text of bytes the display had before is taken, as
  theirs ([ARCHIVIST.md](./ARCHIVIST.md#the-http-surface)), and the job says
  `added`. An addition refused with another status, or not answered, fails a job
  for a text with no class, with the gateway's words as its error.
  *Held by `worker-service/text`, `worker-service/yield_pdf`.*
- **W10.** The result of a job for a text is an
  [`AnchoredTextJobDone`](../definitions/schemas/components/schemas/anchored_text_job_done.ml):
  `{"anchoredText": "added"}`, or the reason nothing was added. A decline that
  was added is the job's result too, as a `mark` job's is ([N2](#declines)):
  `{"declined": true, "reason": <the decline's>}`. Each says which content it is
  about, as its `contentChecksum`: that of the bytes the job read, or, where it read
  none, the display's by the description. It names none where the record has none to
  name: the resource has no display, or the job ends as `content-unrecorded`. So
  whoever wanted the text of one content learns whether a worker has seen it.
  *Held by `worker-service/text`.*
- **W11.** A job for a text reports `loading` at 10, before it reads the
  display's bytes, and after each page `analyzing` at `10 + floor(85 × read /
  pages)`, of the pages read so far and all there are. It says its last report
  again every `inferenceHeartbeatMs` while the bytes or a page are being read, so
  that a large file or a slow page is not taken for a job that stalls. A job that is done says so by its
  end alone, and one that read no bytes makes no report.
  *Held by `worker-service/text`, but for a report that is said again.*
- **W12.** A job for a text that was cut off begins with the first page again:
  it states no checkpoint, and reads none. It is tried once more at most
  ([`definitions/tables/jobs/budgets.ml`](../definitions/tables/jobs/budgets.ml)).
  *Held by `worker-service/text`.*

## Telemetry

- **T1.** A service started with `OTEL_EXPORTER_OTLP_ENDPOINT` exports, as
  `xynolog-worker`, under a resource of exactly the keys the table's
  `resource` rows list for the worker: its name and its version. It serves
  several knowledge bases, so its resource names none
  ([T4](#telemetry)). It exports exactly what
  [`definitions/tables/service_telemetry/telemetry.ml`](../definitions/tables/service_telemetry/telemetry.ml)
  lists for the worker, and the rows of
  [`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)
  the first names for it under `sdk`. Every span and metric it exports
  is one of those rows, of the row's kind, carrying only the row's
  attributes, and, where the row lists values, only those values; and every
  one of those rows that the service's work can make arrives, with every
  attribute the row does not mark as conditional.
  *Held by `worker-service/exported`.*
- **T2.** A job is a `job:{jobType}` span, from the claim that handed it over
  to its end, and is counted (`xynolog.job.outcome`) and timed
  (`xynolog.job.duration`) by its type, its motivation when it is a `mark`
  job, what it yields when it is a `yield` job, and how it ended:
  `completed`, a declined job among them, `failed`, or `released`.
  *Held by `worker-service/exported`.*
- **T3.** A generation is a span, `inference:structured` when it asks for an
  array of objects and `inference:text` when it does not, that names the
  engine's provider and model and the tokens asked for. It is counted
  (`xynolog.inference.calls`) and timed once, by how it ended, however many
  times its request was made ([F10](#failures)). One whose answer was read as
  what it asked for, a text or an array, is counted `success`, and every other
  is counted `error`, on every provider: one refused or left unanswered, and
  one answered with what cannot be read, whatever tokens the answer cost. One
  its provider was never asked for ([F13](#failures)) is not counted. The
  tokens its provider
  reported for it are counted as reported (`xynolog.inference.tokens`), what
  the model read as `input` and what it wrote as `output`, under the provider
  and the model. What learns a model's limits ([M2, M5, M6 and M8](#limits))
  is no generation, and is not counted.
  *Held by `worker-service/exported`, `worker-service/on_anthropic`, and by the `counted` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml), for the outcome.*
- **T4.** Each span and data point of a row that lists the worker alone
  carries `xynolog.kb`: the DID of the knowledge base whose claims handed
  the job over, `did:web:` and the domain its document names there. Of a
  service of two knowledge bases, what it records of each job names that
  job's own. The rows it shares with others name none: what the process says
  of itself, the SDK's rows, and what a provider's driver counts of a
  generation (`xynolog.inference.*`), since one engine's client serves every
  knowledge base that names it.
  *Held by `worker-service/exported`.*

## Environment

Beside its document, a Worker service reads its environment for the key it
signs in with (`XYNOLOG_OIDC_CLIENT_KEY`, [B3](#configuration)), for the keys
its document names
([B4](#configuration)), and for the variables of this section. Its own code
reads no other. The libraries it is built on read some unasked. Its
OpenTelemetry SDK and exporter read the standard variables they read on
their own, but none that would say where its telemetry goes, the name it
goes under, or what else it says of the service: the first two are this
section's to say ([E1](#environment), [E3](#environment)), and the rest the
telemetry table's ([T1](#telemetry)). A provider's library reads those of
its own, such as a proxy and the certificates it trusts.
[`definitions/tables/service_environment/variables.ml`](../definitions/tables/service_environment/variables.ml) lists
these for the Worker service, but the keys its document names. `PATH` is among them,
and is where it finds `tesseract`, and no other program, when an entry of its document
reads files ([W5](#giving-a-resource-its-text)). It tells no process it starts
anything of its environment ([S2](#a-process-for-each-document)).

- **E1.** `OTEL_EXPORTER_OTLP_ENDPOINT` is the OTLP/HTTP collector the
  service's spans and metrics are exported to ([T1](#telemetry)). Without it,
  and without `OTEL_CONSOLE_EXPORTER`, the service exports nothing and writes
  no span or metric anywhere.
  *Held by `worker-service/environment`.*
- **E2.** Every message a job sends is in the job's trace: its `bus.emit`
  spans share the trace of the job's own span. Each job's trace is its own
  ([WORKER-CONTRACT T1](./WORKER-CONTRACT.md#traces)): the job's span
  continues the trace of the `job:claimed` that handed it over, the second
  job an engine runs is not in the trace of its first, and the claim an engine
  makes when it has ended a job is not in that job's trace.
  *Held by `worker-service/environment`.*
- **E3.** `OTEL_SERVICE_NAME` is the `service.name` its spans and metrics
  carry; `xynolog-worker` when unset or empty.
  *Held by `worker-service/environment`.*
- **E4.** `OTEL_SDK_DISABLED` set to `true` exports nothing, whatever else is
  set.
  *Held by `worker-service/environment`.*
- **E5.** `OTEL_CONSOLE_EXPORTER` set to `true`, with no
  `OTEL_EXPORTER_OTLP_ENDPOINT`, writes spans and metrics to the service's
  output instead of exporting them.
  *Held by `worker-service/environment`.*
- **E6.** `OTEL_METRICS_EXPORTER` set to `console` writes metrics to the
  service's output, while spans still go to `OTEL_EXPORTER_OTLP_ENDPOINT`.
  *Held by `worker-service/environment`.*
- **E7.** `OTEL_METRIC_EXPORT_INTERVAL` is the milliseconds between metric
  exports; 30000 when unset.
  *Held by `worker-service/environment`.*
- **E8.** `OTEL_BSP_SCHEDULE_DELAY` is the milliseconds a finished span waits
  to be exported in a batch; 5000 when unset. The OpenTelemetry SDK reads it,
  not the service's own code.
  *Held by `worker-service/environment`.*
- **E9.** `XYNOLOG_BUS_LOG`, with any value that is not empty, writes one line
  to the service's output for each frame it sends, beginning `[bus EMIT]
  <channel>`, and one for each frame it receives, beginning `[bus RECV]
  <channel>`. Unset, it writes none.
  *Held by `worker-service/environment`.*
- **E10.** `SUPERVISE_EVENTS` is the supervisor's events log, one `starting
  <name>` line for each life of the process, and `SUPERVISE_NAME` is that
  name. With both, the service reports `xynolog.process.restarts`: the lives
  the log records, less one. Without either, the metric does not exist.
  *Held by `worker-service/environment`.*
- **E11.** `LOG_LEVEL` and `LOG_FORMAT` are not read. How much the service
  logs, and in which form, are its document's `logLevel` and `logFormat`.
  *Held by `worker-service/environment`.*

## Output

- **O1.** Every line a service that has started writes is a log line, on
  stdout, in the form its document's `logFormat` names
  ([`LogFormat`](../definitions/schemas/components/schemas/log_format.ml)): what it
  reads of a model's answer and what it cannot anchor are log lines like any
  other. It writes nothing to stderr. Beside its log it writes only what
  [E5, E6 and E9](#environment) have it write.
  *Held by `worker-service/output`.*
- **O2.** An engine's driver logs each generation it asks for and what comes
  of it, at the level, in the words and with the facts
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml)
  states under `logged`. Before it is asked: `ollama-asked` on an Ollama
  engine, and `asked` or `asked-structured` on any other. Of an answer read:
  `ollama-answered` on an Ollama engine, and `answered` or
  `answered-structured` on any other; and `ollama-thinking` or
  `together-thinking` for one that reasoned out of sight. Of one that is not:
  `ollama-empty`, `anthropic-empty`, `google-empty`, `openai-empty` or
  `together-empty` for an answer with no text, and on every engine
  `unreadable` for a text that cannot be read as an array of objects,
  `not-an-object`, `several`, `withheld` and `generation-failed`. Of a
  generation that has no answer, once it is not asked again:
  `generation-refused` or `generation-unanswered`.
  *Held by `images/packages/rust/inference-drivers/tests/ollama/logged.rs`, `images/packages/rust/inference-drivers/tests/anthropic_logged/main.rs` and `images/packages/rust/inference-drivers/tests/google_logged/main.rs`, and, for the other providers' answers, by the `answers` of [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*

## Stopping

- **P1.** On `SIGTERM` or `SIGINT` a service stops each of its workers, at every
  knowledge base at once, as [WORKER-CONTRACT § Stopping](./WORKER-CONTRACT.md#stopping)
  has a worker stop: it says at each that none of them takes a job now, and gives
  back what they hold. Then it exits with status 0. Its health answers no more.
  *Held by `worker-service/stop`.*
- **P2.** A job that is held is given back, `released`, and waits for somebody
  again: what it finished is what its checkpoints have said. The service waits
  for no model, no page and no commit first, and a request to its provider that
  is under way ends with the process, unanswered. **But a job that has sent its
  upload is finished:** the service waits for the answer, and says `completed`.
  It makes no text of a PDF that it made so, and no citation on anything:
  `citationsDropped` counts them all.
  *Held by `worker-service/stop`, `worker-service/on_anthropic`.*
- **P3.** Whoever stops the service gives it 30 seconds. What it has not said
  by then is found when it next starts
  ([WORKER-CONTRACT G4](./WORKER-CONTRACT.md#saying-who-works-here)). A claim, or
  a list of its workers, that is refused refuses nothing at a knowledge base: the service
  logs it, `claim-declined`, and goes on as
  [WORKER-CONTRACT](./WORKER-CONTRACT.md#claiming) has a worker do.
  *Held by `worker-service/stop`, for how long it takes, and by `images/packages/rust/worker-agent/src/tests/engine.rs`, for what is logged.*
- **P4.** A held job that stalls
  ([WORKER-CONTRACT V2](./WORKER-CONTRACT.md#liveness)) ends its knowledge
  base's work, which the service starts again ([R3](#knowledge-bases)).
  *Held by `images/packages/rust/worker-agent/src/tests/engine.rs`, `images/packages/rust/worker-agent/src/tests/agent.rs` and `images/packages/rust/worker-agent/src/tests/knowledge_base.rs`, on a clock they move.*
