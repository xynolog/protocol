# Worker-service conformance suite

A black-box suite for the Worker service: the process a worker image runs. It
starts the service from a command, with a configuration document and an
environment, and meets it only where the rest of Xynolog does: on the bus and
at the gateway's HTTP surface, at its provider, at its health port, and in
what it writes and how it exits. It checks what the service does against
[contract/WORKER-SERVICE.md](../../../contract/WORKER-SERVICE.md).

The [worker suite](../../worker/README.md) holds an SDK's claiming to
[the worker contract](../../../contract/WORKER-CONTRACT.md), through a
driver. This one holds the service: how it boots, what it claims, what it asks
a model, what it commits, how it ends a job, how it stops.

The suite imports nothing from a Worker service, and nothing a Worker service
is built on. What names one is the one entry of `workerServices` in the run's
[implementations file](../../README.md#implementation-manifest), whatever its
name; the suite refuses a file whose `workerServices` names none, or more than
one. Xynolog's names the Rust Worker's binary, built in the consumer
repository.
Another implementation is judged by a run of its own, with a file of its own.

A Worker service is given its settings as the protocol's configuration
document, [`WorkerConfig`](../../../definitions/schemas/worker/worker_config.ml), at the
path its `--config` flag names, written into a home of the process's own
([harness/worker_service.ml](../harness/worker_service.ml)). The harness
refuses to start it with an environment variable that
[`definitions/tables/service_environment/variables.ml`](../../../definitions/tables/service_environment/variables.ml)
does not list for it.

Every text a case holds is Protocol's:

- the prompts a service sends and the requests it sends each in, from
  [`definitions/tables/worker/prompt_cases.ml`](../../../definitions/tables/worker/prompt_cases.ml);
- what each answer is asked for in, from
  [`definitions/tables/worker/answer_formats.ml`](../../../definitions/tables/worker/answer_formats.ml);
- what a service says when it refuses to start, fails a job or logs a
  knowledge base's trouble, from
  [`definitions/tables/worker/messages.ml`](../../../definitions/tables/worker/messages.ml)
  and, for a refusal to start it shares,
  [`definitions/tables/service_environment/boot_refusals.ml`](../../../definitions/tables/service_environment/boot_refusals.ml);
- what it says is a refused document's fault, from
  [`definitions/tables/client/fault_words.ml`](../../../definitions/tables/client/fault_words.ml);
- what it logs when a knowledge base is confirmed, from
  [`definitions/tables/service_telemetry/messages.ml`](../../../definitions/tables/service_telemetry/messages.ml);
- the members of its health, from
  [`WorkerHealth`](../../../definitions/schemas/worker/worker_health.ml).

## The world around a Worker service

Each file runs its cases in a world of its own
([harness/worker_service_world.ml](../harness/worker_service_world.ml)). Its
knowledge base, which every case's service serves, is the suite's own
identity in [`definitions/tables/kb_identity/cases.ml`](../../../definitions/tables/kb_identity/cases.ml),
and a case of a service of two knowledge bases has it serve the world's
second beside it, another case of that table. Each knowledge base has:

- the trusted issuer, which holds the public half of the service's key on a
  client of that knowledge base's own (the two clients are named apart),
  grants that account no role, marks it an agent's, and calls it
  by a name of its own: the gateway names the service by that account, as one
  agent there, whatever engines it runs, and tells the record that name. A
  case can have it fail a grant first, answered 503 or its connection ended
  unanswered;
- a real gateway, on the in-process plane, with the harness's stand-in
  Archivist ([harness/archivist_standin.ml](../harness/archivist_standin.ml))
  behind it for a resource's bytes, those of a PDF's anchored text among
  them, and for what the service uploads: resources, and the texts it adds to
  them;
- a recording proxy in front of the gateway
  ([harness/client_proxy.ml](../harness/client_proxy.ml)), which that
  knowledge base's `gatewayUrl` names in the service's document: everything
  the service sends the gateway is read from it as a transcript, in order
  (its sign-in, the streams it opens and what each carries, each emit, each
  read of bytes, each upload), and a case can end the
  service's connections through it, which the service meets as a stream that
  drops;
- the suite itself on the gateway's bus, as the two parties a worker asks
  things of there. As the dispatcher it answers `job:claim` from the jobs a
  case queued at that knowledge base, with `none-pending` when no queued job
  matches the claim's filters. As the record it answers `browse:kb-requested`
  with that knowledge base's domain, or as a case scripts it (another domain,
  `browse:kb-failed`, or no answer until the case lets it give one), and
  `browse:resource-requested`, `mark:commit` (an annotation is recorded once,
  by its id) and `browse:annotation-requested`.

Beside them, shared by every knowledge base's engines:

- the engines a case's service runs, two of Ollama and two of Anthropic, the
  world's own fixtures;
- a stand-in Ollama ([harness/ollama.ml](../harness/ollama.ml)), which the
  `baseUrl` of an Ollama engine names. It answers `POST /api/show` with the
  context length a case set, or refuses it, or ends the connection
  unanswered, and `POST /api/generate` with what the case scripted, and
  records every request as it was sent;
- a stand-in Anthropic ([harness/anthropic.ml](../harness/anthropic.ml)),
  which the `baseUrl` of an Anthropic engine names. It plays the provider
  under version 2026-10-21 of its API: it takes a request only with the key
  as `Authorization: Bearer <key>`, and refuses with 400, on every model, a
  generation that carries `temperature`, `top_p` or `top_k`. It answers `GET
  /v1/models/{model}` with what a case said of the model, and `POST
  /v1/messages` with what the case scripted: an answer, as one message or as
  the stream of events the request asked for, a refusal, a held answer, or a
  connection ended unanswered. A refusal may carry headers, and so may one
  of the Models API. It records every request with its headers.
  Its key reaches the service in the variable the engine's `apiKeyEnv` names,
  which is none the provider's own library reads.

A few cases have the service find a stand-in for `tesseract` first on its `PATH`
([harness/reader_standin.ml](../harness/reader_standin.ml)), as a file that has
broken the program reading its pixels, or has taken it over. In `text.ml` the
stand-in tries to get at the service's key and its memory, to end it, and to
reach the network, and answers with what came of it, which the service adds as
the resource's text. First the case itself tries the same of a process that has
a key, and that nobody hides, and gets all of it: so what the stand-in is
refused, the service refused it. In `bad_document.ml` it crashes, never ends,
answers with what is no table, takes memory until it is stopped, or answers
until it is stopped. It is this harness's program, copied to
`/tmp/xynolog-conformance-reader`, and what a copy is to do is written into its
bytes. One case at a time has that place, so each of these runs with no other
case beside it. Any user can start it, but a service that may start only a `tesseract` of
a fixed path can't start this one, which is the first on its `PATH`. It is asked
as `tesseract` is: `--version`, `--list-langs`, or an image and where to write,
with `tsv` among the rest. It answers with the table, and with its text after
that where the service asks for one too. A service that asks `tesseract` for
another output has the stand-in taught it. It needs about 350 MiB of address space to start: a
service that gives `tesseract` less than that refuses to start with it. The two
that go on until they are stopped end at 4 GiB of memory, of which sixteen
processes take a share each where it can start them, and at 1 GiB of answer: a
service that lets it come so far fails the case. In one case more it finds
nothing in any image, of a page that places one large image forty times, and the
service itself may hold 2 GiB at the most. A scan of four pages, each of which
takes all its time, may take half of what the four come to. **Those four figures
are this suite's,** and the contract states none.

No dispatcher, no Archivist, no Smelter and no model runs. This is the tier
that sees every message the service sends.

The service's key is the world's own, in `XYNOLOG_OIDC_CLIENT_KEY`; which
client it signs in as at each knowledge base is its document's. A case starts
a fresh service, which is stopped when the case ends. A job a case queues
has an id the harness mints, as the dispatcher mints one; a resource a case
makes is `res-ws-<name>`, so an annotation's id, which its resource is part
of, is the same every run.

## What every case holds a Worker service to

Whatever a case is about, it also fails a service that:

- asks a gateway for anything the gateway refuses: each gateway is the real
  one, and holds every emit to its channel's schema and every route to its
  rules;
- asks a provider for a generation the case did not script, or for any path
  but the two of Ollama's and the two of Anthropic's above;
- commits under a job or ends it, done or failed, with anything but
  the `instrument` that
  [G6](../../../contract/WORKER-SERVICE.md#the-agent) has that message carry:
  the job's own, and none on what a service that stops gives back;
- asks the stand-in Anthropic for anything without the key, or about a model
  the case has not described, or for a generation that carries
  `temperature`, `top_p` or `top_k`;
- puts on the bus, or has the gateway ask the Archivist for, what the spec
  does not allow.

The suite must hand a service only what the spec allows, too: a job it queues
is held to `JobClaimedResult`, and everything the stand-in Archivist answers
is held to the Archivist's spec.

## What a case compares, and how

- **Prompts and requests** are the rows of
  `definitions/tables/worker/prompt_cases.ml`: a case names the row, and holds
  the whole body of each request to the provider and the order the requests
  arrive in. Of Ollama, that is the model, the prompt, `stream`, `think`, the
  three `options` and the `format`; of Anthropic, the model, `max_tokens`, the
  one message, the `output_config` and, of a long generation, `stream`, and no
  `temperature`.
- **Annotations** are compared whole: `id`, selectors and body, in the
  batches they were committed in, so one that says who made it, or with what,
  fails. `created` must be an instant and is otherwise the service's own. The
  annotations a `yield` job commits are on, or point at, a resource the case
  learns of only as it runs, so a case works their ids out from what they are,
  by the rule of
  [`definitions/tables/annotations/id_cases.ml`](../../../definitions/tables/annotations/id_cases.ml).
- **Messages a service waits on** (the claim, each read of the
  description, the read of the resource's bytes or of its anchored text's, each commit and each
  checkpoint, the settle, the next claim) are compared in the order the
  gateway received them. What a service says at a knowledge base as it
  starts there (its sign-in, the question of which knowledge base this is and
  the stream it is asked on, and its own stream) is compared apart, against
  the frames its streams carried, on the one clock the proxy keeps.
- **Health** is held to the spec's `WorkerHealth` each time a case reads it,
  and then compared as the case needs.
- **Progress reports** are compared as a set with repeats: every report, as
  often as it was made, in no order. A service does not wait for the gateway
  to take one before it goes on, so where they fall among the other messages
  is not fixed.
- **What a service says** (an error, a log line) is held to its row of
  `definitions/tables/worker/messages.ml` or
  `definitions/tables/service_telemetry/messages.ml`, filled as the case fills
  it.
- **A stop of a job** is asked for while the provider's answer is held, and
  the answer is let go only when the service has heard of the stop, as its log
  then says (Q4).
- **Text** in most fixtures is of the Basic Multilingual Plane, with
  characters outside ASCII ahead of most spans: an offset counted in bytes
  fails. The texts of `code_points` have characters outside that plane ahead
  of their spans, inside them, and throughout the pieces of a long text: an
  offset or a length counted in UTF-16 code units fails.

## The cases

What the files share is [`support.ml`](support.ml).

| Case | File | Rules of WORKER-SERVICE.md |
|---|---|---|
| `boot` | [`boot.ml`](boot.ml) | B1 to B9, R5 |
| `started` | [`started.ml`](started.ml) | G1 to G6, H1 |
| `knowledge_bases` | [`knowledge_bases.ml`](knowledge_bases.ml) | G1, G4 to G6, H1, R1 to R4 |
| `limits` | [`limits.ml`](limits.ml) | M1 to M3, M5 |
| `highlighting` | [`highlighting.ml`](highlighting.ml) | G6, J1, J2, D1 to D3, D8, D9, D11 to D13, D15 to D17, K1, F9 |
| `commenting` | [`commenting.ml`](commenting.ml) | D8, D9, D12, D17, K2 |
| `assessing` | [`assessing.ml`](assessing.ml) | D5, D12, D17, K3 |
| `linking` | [`linking.ml`](linking.ml) | D8, D12 to D15, D18, K4 to K6 |
| `tagging` | [`tagging.ml`](tagging.ml) | D9, D12, D14, D15, D19, K7 |
| `anchoring` | [`anchoring.ml`](anchoring.ml) | D8 |
| `prompts` | [`prompts.ml`](prompts.ml) | D2, D3, K1 to K4, K7, Y2 |
| `chunks` | [`chunks.ml`](chunks.ml) | D3 to D6, D13, D17 |
| `code_points` | [`code_points.ml`](code_points.ml) | D3 to D5, D9, D12, D13, D17 |
| `on_pdf` | [`on_pdf.ml`](on_pdf.ml) | J2, D10, D12, N1, N2, N4, N5 |
| `declines` | [`declines.ml`](declines.ml) | G6, J2, N1, N3, N6 to N8 |
| `failures` | [`failures.ml`](failures.ml) | G6, D3, F1 to F5, F7, F8, F14 |
| `halved` | [`halved.ml`](halved.ml) | F6 |
| `resume` | [`resume.ml`](resume.ml) | D13 to D15, D18, U1 to U3 |
| `cancel` | [`cancel.ml`](cancel.ml) | Q1 to Q5 |
| `text` | [`text.ml`](text.ml) | W1 to W5, W8 to W12, Q6, S1, S2 |
| `bad_document` | [`bad_document.ml`](bad_document.ml) | S1 to S4, W6, Y19 |
| `yield` | [`yield.ml`](yield.ml) | G6, J3, Y1 to Y8, F4, F16 |
| `yield_pdf` | [`yield_pdf.ml`](yield_pdf.ml) | Y8, Y10 to Y13, Y15 to Y20, W8, W9, Q3 |
| `exported` | [`exported.ml`](exported.ml) | T1 to T4 |
| `environment` | [`environment.ml`](environment.ml) | E1 to E11 |
| `output` | [`output.ml`](output.ml) | O1 |
| `stop` | [`stop.ml`](stop.ml) | G6, P1 to P3, R2, R5 |
| `on_anthropic` | [`on_anthropic.ml`](on_anthropic.ml) | G6, M5, D7, D20, D21, K8, F3 to F5, F10 to F15, Q4, Y3, Y9, T3, P2 |

`on_pdf`, `on_anthropic` and `exported` are named apart from the harness's
own `Pdf`, `Anthropic` and `Telemetry`, which a file of the same name would
hide.

## What the suite cannot show

| What | Why no case holds it |
|---|---|
| The budget of an Anthropic model whose own ceiling on what it writes leaves it 64 tokens or fewer to read | The document does not cover it. A model with 37 tokens of room fails its job where one with none is asked, and no case holds either until it is settled which is meant |
| Which of a generation's two token counts is what the model read (T3) | The receiver keeps a metric's values apart from its attributes. `on_anthropic.ml` holds that the two counts are the two the provider reported, and that both directions are counted |
| An engine of Google, OpenAI or Together (M6 to M8, D22 to D27, F15) | Not played. What its driver is told of a model is read from a catalogue whose form is the implementation's, so the suite has no document to start one with. Every implementation's own tests run [`definitions/tables/inference/driver_cases.ml`](../../../definitions/tables/inference/driver_cases.ml) against a server they play |
| The `temperature` that an engine of Google, OpenAI or Together says its job was done at (G6) | Those engines are not played, and the driver's cases hold what is asked of a provider, not what the service says of a job |
| A stream that is ended as a whole one is, with its message not at its end | Not written: `on_anthropic.ml` holds one whose connection ends partway |
| A wait of two minutes that is waited, and a wait stated as a date (F11) | A case cannot wait two minutes. `on_anthropic.ml` holds a wait of two seconds as waited, and one of two minutes and a second as not waited, by `retry-after` and by `retry-after-ms`. The edge and the date are `askings` of [`definitions/tables/inference/driver_cases.ml`](../../../definitions/tables/inference/driver_cases.ml), which each driver's own tests run, on a clock they move |
| Where on the page a citation is that is placed by the text the service read itself (Y15, Y16) | Readers differ in where a word's edges fall, so that case holds the page and the words. The rectangles are held by the text a case adds first: the words and the places once read out of that PDF, as the `typst` 0.15.1 of the service's image laid it out. A service with another `typst` may lay it out otherwise, and then the case is measured again |
| A display that is too large (W3) | Not written: the gateway would have to serve more than `largestPdfBytes` bytes. Every implementation's own tests run [`definitions/tables/worker/extraction_cases.ml`](../../../definitions/tables/worker/extraction_cases.ml), which has one |
| A PDF whose text has more words than `largestTextWords` (W4) | Not written: the case would have to make a PDF of so many words, and the service to read it. An implementation's own tests hold its count of words to the number |
| A scan in any other language than English and German, or in Chinese in traditional characters (W4) | Not written: the suite has no scan in one. An implementation's own tests hold the languages its OCR engine has data for to [`definitions/tables/locales/registry.ml`](../../../definitions/tables/locales/registry.ml) |
| That a process that opens somebody else's file finds no key with what started the service (W5) | Here the suite starts it. What does so elsewhere is the implementation's, and its own tests look at that |
| What the process that opens the PDF can get at (W5), and that the service goes on whatever a PDF does to it (S1, S3, S4) | The service brings what opens it, so no case can put a stand-in in its place. `bad_document.ml` has a real PDF for it once, with more in it than a service has room for. An implementation's own tests try there what these two files try of the process that reads the pixels |
| That a process holds nothing else of the service's open, and that its directory is removed (S2); and that one image is read at a time (W7) | Nothing outside a service sees what it starts. `boot.ml` holds that the OCR engine is looked for on the `PATH` |
| That the system ends a process, and not the service, where memory runs out all the same; and that the files in a process's directory count with what it writes (S3) | A case that used up the memory, or the disk, of the machine the suite runs on would end more than the service. An implementation's own tests try it, in a container of their own |
| A compile that writes without end (S3, Y19) | Not written: what a source has the compiler say, it holds in memory first, so its memory would end it. `bad_document.ml` holds the limit of that |
| That a long scan is read to its end, and that the time a process waits for another isn't counted (S3, W6) | Not written: the first would take as long as a long scan does, and the second two scans that each take minutes |
| What becomes of a scan with more to read than the image whose process ended twice (W6) | Not written: the stand-in reads every image alike |
| What a service leaves behind that fails `bad_document.ml` | The suite may not be able to end its stand-ins, by how the service keeps them apart. One that never ends goes away by itself after 15 minutes, and a case that comes before that may find it |
| How long an implementation takes to decode one large image forty times | Not measured. The case gives the job 300 seconds |
| What W5 and S3 name, on another system than the suite runs on | A service may do it another way on each, and the case holds the one it runs on. An implementation runs it on every system it is for |
| A stop that is asked for between two pages (Q6), and a last report that is said again while a page is read (W11) | A case cannot hold a page while it is read. `text.ml` holds one that is asked for before the first |
| That the annotations a generation's citations name are asked for together (Y7) | Not written: the suite answers each as it is asked, so asking in turn looks the same |
| A cited annotation the knowledge base does not answer for within `busRequestTimeoutMs` (Y7) | It is thirty seconds, which a case cannot shorten. `yield.ml` holds one that is not there |
| That a PDF's citation of an annotation names its passage, and when that annotation is read (Y7) | Not written: no source `yield_pdf.ml` scripts cites one |
| A compiler that cannot be run, or that leaves no PDF (Y11) | The suite starts the service with the compiler its image has |
| A compile of the marked source, or the asking where its marks landed, that is not done in its time (Y19) | Not written: it would take the suite another thirty seconds, and the source without its marks would have to compile. `yield_pdf.ml` holds a source with no mark |
| A compiler that asks for a package over the network itself, with no proxy (Y20), where the suite runs with no network | It is refused there whatever the service does. Where `packages.typst.org` answers, `yield_pdf.ml` catches it: the package is fetched, and the source compiles |
| Which PDF of a source that cites is uploaded, the one compiled with its marks or the one without (Y13) | A mark draws nothing, and moves the letters beside it by a fraction of a point: the two read alike |
| A document of more than `maxGeneratedBytesCount` bytes (Y14) | Not written: the model's answer, or the PDF made of it, would be that large |
| A real dispatcher, Archivist or Smelter | The suite stands in for them, so that it can hand a service answers a correct one never gives and see every message |
| How long a knowledge base in trouble waits after its first start again, and its ceiling (R3) | The first wait is stated in the log and held as waited; the doubling and `maxReconnectMs` take seconds to a minute that a case cannot shorten. The consumer repository holds them, on a clock it moves |
| A knowledge base whose confirmation is not answered in time, or is answered that nothing answers it for as long as it is asked again (R1, R3) | The request's deadline is the SDK's `busRequestTimeoutMs`, thirty seconds, and asking again while nothing answers takes about five and a half minutes, neither of which a case can shorten. The suite answers `browse:kb-requested` from the start, so the gateway never answers that nothing does. `knowledge_bases.ml` holds a confirmation held unanswered for less, and, as the trouble that is started again, a grant its issuer answers 503 or ends unanswered; the consumer repository holds the asking again, on a clock it moves |
| A sign-in, or the gateway's naming of the agent, accepted and never answered (R3) | Its deadline is the SDK's `httpRequestTimeoutMs`, thirty seconds, which a case cannot shorten. `knowledge_bases.ml` holds a grant whose connection ends unanswered |
| A knowledge base whose stream is closed, so that nothing more can be claimed there (R3) | Nothing outside a service closes its stream: a transport's stream is `closed` only once its client is disposed ([TRANSPORT-CONTRACT § State](../../../contract/TRANSPORT-CONTRACT.md#state)). One a case ends through the proxy drops and is opened again, which `knowledge_bases.ml` holds as no trouble |
| A knowledge base whose gateway refuses to name the agent (R2), or answers its naming with a status the `refresh` rule tries again (R3) | Not written: `knowledge_bases.ml` holds an issuer that refuses the sign-in, and one that answers it 503 or not at all, and `stop.ml` a claim refused as unauthorized |
| M4, the time F9 gives a generation, P4 and R3's stalled job: the clocks | `inferenceLimitsTimeoutMs` for a provider's limits, `inferenceTimeoutMs` for a generation and every asking of it, `heldJobStallMs` for a stalled job: ten and fifteen minutes. A service takes them from no document a case could shorten. The consumer repository holds them, on a clock it moves |
| K6 for a piece taken to have missed mentions that can be cut smaller, and F7 for an answer not had in time or unreadable for a reason the provider does not state | Not written: `linking.ml` holds a count that answers no count, `halved.ml` holds the halving of a piece whose answer is cut off, and `failures.ml` that of one whose model finished and could not be read. A generation not had in time takes the `inferenceTimeoutMs` of F9 |
| The commit whose acknowledgement is lost, and a job whose commit ended with no answer (F8) | [WORKER-CONTRACT A5](../../../contract/WORKER-CONTRACT.md#committing-annotations), held by the worker suite: a service waits a minute for an acknowledgement, and gives up after two |

## Adding an implementation

Name its command as the one entry of `workerServices` in an implementations
file of its own, built in the repository that owns it. It is started as
Xynolog's is: `<command> --config <document>`, with the variables
[WORKER-SERVICE.md § Environment](../../../contract/WORKER-SERVICE.md#environment)
names, any variable its document's `apiKeyEnv` names, and `PATH`. It passes
every case unchanged.

## Running it

The implementation is built in its owning repository and named in an
implementation manifest. This suite does not build consumer code. From the
repository's root, since the environment's cases read `contract/`:

```bash
dune build --root conformance/ocaml
```

```bash
./conformance/ocaml/_build/default/bin/main.exe worker-service --implementations /absolute/path/to/implementations.json
```
