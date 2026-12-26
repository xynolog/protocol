# Yield

Yield brings a resource into the knowledge base: by upload, by generation, or by cloning one that exists. It is one of the four writing verbs, with [Mark](MARK.md), [Bind](BIND.md) and [Frame](FRAME.md).

A resource is anything a knowledge base holds: a document, an image, a PDF, any file. Once yielded it can be annotated, linked, gathered around and searched for.

A message is a resource too. Yield brings one in with the turn of the [conversation](#conversations) it is.

## Operations

| SDK method | Returns | On the wire | Answered by |
|---|---|---|---|
| `yield.resource` | an upload: its progress, then the new resource's id | `POST /resources`, a multipart upload | the archivist, through the gateway |
| `yield.representation` | an upload: its progress, then the representation as the resource holds it | `POST /resources/{id}/representations`, a multipart upload | the archivist, through the gateway |
| `yield.anchoredText` | an upload: its progress, then the representation as the resource holds it | `POST /resources/{id}/representations`, a multipart upload | the archivist, through the gateway |
| `yield.delegate` | a delegation: the job, each time it changes, until it has ended | `job:create`, with job type `yield` | the dispatcher admits it; whoever takes it does it |
| `yield.delegateAnchoredText` | a delegation: the job, each time it changes, until it has ended | `job:create`, with job type `yield` | the dispatcher admits it; whoever takes it does it |
| `yield.cloneToken` | a short-lived token for one resource | `yield:clone-token-requested` | the archivist |
| `yield.fromToken` | the resource a token names | `yield:clone-resource-requested` | the archivist |
| `yield.createFromToken` | the id of the new copy | `POST /resources`, an upload carrying the token | the archivist, through the gateway |
| `yield.message` | an upload: its progress, then the id of the resource the message is | `PUT /conversations/{conversationId}/turns/{turnId}`, a multipart upload | the archivist, through the gateway |
| `yield.turn` | nothing | `yield:add-turn` | the archivist |
| `yield.givenText` | an upload: its progress, then the id of the resource the text is | `POST /given-texts`, a multipart upload | the archivist, through the gateway |

The return shapes are the SDK's, the same in every language: see [the reactive model](https://github.com/xynolog/docs/blob/main/builder/REACTIVE-MODEL.md).

## What it records

Each of these is appended to the event log and delivered to clients:

| Event | Records | Delivered to |
|---|---|---|
| `yield:created` | A resource came into being: its name, its media type, where its bytes are stored, who asked for it and who made it, and the address it came from when its uploader stated one | everyone |
| `yield:cloned` | A resource was created as a copy of another | everyone |
| `yield:updated` | A resource's content was replaced | everyone |
| `yield:moved` | A resource's file moved in the working tree | everyone |
| `yield:representation-added`, `yield:representation-removed` | A rendition of the resource was added or removed | clients viewing that resource |
| `yield:turn-added` | A message joined a conversation: which turn it comes after, and the run that made it, when one did | everyone |

## Rules

**A resource can hold several files, and one is its content.** Each is a representation, and its `rel` says what it is for: the `display` is what a reader shows and annotations attach to, a `source` is what the display was made from. The file a resource is created with is its display, and it has no other. Further files come with it, in the same upload (`representations` of `yield.resource`), or later (`yield.representation`), by the same rules. See [`Representation`](../../definitions/schemas/components/schemas/representation.ml).

- A resource holds the same bytes once. Adding bytes it holds records nothing, and answers with the representation that holds them.
- One upload that brings a resource with its further files is refused whole or recorded: a refused file leaves no resource without it. When a crash, or a record that is refused, comes between the resource and one of its files, the same upload sent again adds the file, or is refused if another file has taken its place since.
- No file of a new resource, its display or another, replaces one that is there already, and neither does an added one. A file of the very same bytes that no resource holds is taken in as it is. A message and a text given to a model are the exception: the Archivist chooses their places, and [stores over what is there](../ARCHIVIST.md#the-working-tree).
- A resource keeps the places of its files, though it be archived or a file be gone: nothing else is stored there. To give a resource new content is [another act](../ARCHIVIST.md#resources), `yield:update`.
- A clone has the files its own upload brings. The source's other representations are not copied.

**Bytes never ride the bus.** An upload is an HTTP request, and so is every read of content. The bus carries what happened to a resource, never the resource. See [what does not ride the bus](../EVENT-BUS.md#what-rides-the-bus-and-what-deliberately-does-not).

**The emitter never names itself.** The knowledge base derives a resource's `creator`, who asked for it, and its `generator`, who made it, from the verified identity of whoever made the request. For a resource somebody makes for themselves they are the same. For a generated resource the creator is whoever the job was for, and the generator is the agent that did it. `wasAttributedTo` lists both.

**What it was made with is the uploader's to say.** An upload can carry an `instrument`: a model and its settings, an application, a scanner. It is recorded on the event as the uploader's own word, and the resource and its display show it. Each further file states its own.

- New content shows what it was made with on the display. The resource goes on showing what it was made with itself.
- A clone's is its own, and never its source's.

See [What it was done with](../ARCHIVIST.md#what-it-was-done-with).

**Generation takes a gathered context and nothing else to say what it is about.** `yield.delegate` is given the context that [Gather](GATHER.md) assembled, as the `context` of its params. The job's resource, and the reference to resolve, are derived from that context's focus. A request that supplies its own ids is refused.

- From an **annotation's** context, the new resource is what the reference refers to. When it is created, the knowledge base links the reference to it, which arrives as a `mark:body-updated` on the source resource.
- From a **resource's** context, there is no reference to resolve. The worker creates a linking annotation on the source resource that points at the new one, so the derivation can be followed.

**A generated resource records what it was derived from.** That provenance is part of `yield:created` and is permanent.

**A resource can record the address it came from.** An upload's `originatedFrom` holds the address of the page, message or file the content was in, and how that address was learned: `given` by the application it was in, `read` by looking for it, or `stated` by a person. See [`ResourceOrigin`](../../definitions/schemas/components/schemas/resource_origin.ml).

- It is the uploader's word. The knowledge base records it and does not check it, and a reader shows an address that was `read` as one that may be wrong.
- It is part of `yield:created` and is permanent: new content for the resource leaves it as it is.
- A whole page and a passage of it have the same address. Nothing says which the resource is.
- A clone has none: an `originatedFrom` sent with a clone token is not read. The clone names its source, which may have one.

**The job's end is the outcome, not `yield:create-ok`.** A generation is finished when the job says so. That it is `complete` is announced to everyone, after every citation the generation produced has been attached to the new resource. The job says what was made for it, in `made`: for a generation, the new resource's id and name. A worker that declined made none, and says why in the job's `result` ([`YieldJobResult`](../../definitions/schemas/components/schemas/yield_job_result.ml)). A link built from that id opens a resource whose citations have landed. See [Jobs](../JOBS.md).

**A generation that asks for citations gets annotations, not inline links.** With `cite` set, each claim the text ties to a source becomes a linking annotation on the generated resource. Its body's `source` is the resource the claim rests on, and, where the passage that was gathered came from an annotation, its `selector` is that annotation's, so a reader opens the source at the passage. A passage that came from no annotation is cited by its resource alone. A citation of something that was not in the context is dropped. The job's result counts both: `citations`, those made, and `citationsDropped`, those that were not.

**What to make, and how to organize it, are open words with known values.** A generation's `task` and `structure` are strings. The values a worker has words of its own for, each with the label to offer it by, are listed in [`definitions/tables/worker/generation_choices.ml`](../../definitions/tables/worker/generation_choices.ml): a client that offers a choice derives it from there. Any other string goes to the model as it is written.

**An anchored text is added by whoever has one.** It is the text of a PDF, or of another file whose text is not its bytes, with the place of each word, and it is a representation of its resource. `yield.anchoredText` adds one. Its caller says the checksum of the bytes it was read from, and, where those have an anchored text, the checksum of the one this is in place of. Each content the display has had has at most one, and the resource shows its present content's. So a text that took so long to read that the resource has new content by now is kept, as the earlier content's, and is shown if that comes back. One that was read from bytes the display never had, or that is in place of another than its content has, is refused. See [`AnchoredTextFields`](../../definitions/schemas/components/schemas/anchored_text_fields.ml).

**A worker can be asked to read one.** `yield.delegateAnchoredText` is given a resource, the media type of its display, without its parameters and in lower case, and the display's checksum, and a worker that reads files of that type adds the text of those bytes, or a decline that says why there is none. It is a `yield` job, as a generation is: its params say that it `yields` an `anchored-text`, and its end says what became of it. Where those bytes have a text already, the job leaves it, unless `replaces` names that text by its checksum. Where the resource has other content by the time the worker begins, the job adds nothing. Who asked is on the job, and the event that adds the text names the job. See [Giving a resource its text](../WORKER-SERVICE.md#giving-a-resource-its-text).

**Nobody has to ask for a first one.** The [Steward](../STEWARD.md) asks for the text of every resource that lacks one, however it came to be there, and once for the same bytes unless that failed for a passing reason. Such a job is for whoever is behind the resource, and says by its `rule` that they did not ask. A person asks for a text to have another in place of the one that is there, or where the Steward has given up.

**The caller says where a file goes.** `yield.resource`, `yield.representation`, `yield.delegate` and `yield.createFromToken` each take its `storageUri`, and none has a default. It is sent as given: nothing makes a place from a title. What is made for a [conversation](#conversations) is an exception, and so is an anchored text: `yield.message`, `yield.givenText` and `yield.anchoredText` take none, and the knowledge base chooses.

- A client may propose a place, and proposes one where there is no file. A clone often keeps its source's title, and the file named from that title in the source's folder can be the source's own. A copy sent there is refused, and its token stays good for another place.
- A place that is taken refuses a generation too, once the model has written: the job fails, and what was written is not kept. Whoever asks for one looks at the place first.

**A clone token is single-purpose.** It names one resource, expires after 15 minutes, and is spent by creating one copy. The copy's bytes are uploaded like any others.

## Conversations

A conversation is messages that answer one another. Each message is a resource, so it can be annotated, linked and searched for as any other can. The conversation holds the links between them: each **turn** is a message, and says which turn it comes after. Two turns that come after one turn are two branches.

`yield.message` uploads a message and adds its turn in one request. `yield.turn` adds a turn whose message is a resource that is already there. The first turn of an id nobody has used begins a conversation, and nothing else does. What it is [called](MARK.md) is Mark's to record, and [Browse](BROWSE.md) reads it.

- **The sender chooses the ids:** the conversation's, and each turn's, run's and call's within it. What is sent again under its ids is recorded once, so a sender that heard no answer sends the same again. Something else under an id that is taken is refused.
- **The knowledge base chooses the file's place,** in the conversation's own folder. A message takes no new content: another message is another turn.
- **People and agents add turns alike,** and anyone who may open the knowledge base may add to any conversation. Who wrote a message is who sent it.

### A model's run

When a model is given a conversation to answer, the application running it records a **run**, so that what the model was given, and what it did, can be read later by anyone. A run is recorded as it goes, and not when it is over: what was recorded stays when the application stops.

| SDK method | Records | On the wire |
|---|---|---|
| `yield.givenText` | a text the model is given beside the conversation: its instructions, or its tool definitions. The same text is one resource, however often it is given | `POST /given-texts` |
| `conversation.startRun` | that a run began: the turn it answers, the texts it is given, and how far back it is shown the conversation | `conversation:start-run` |
| `conversation.callTools` | the tools the model called at once, and what it said beside them | `conversation:call-tools` |
| `conversation.returnTool` | what became of one call, and what the model is told of it | `conversation:return-tool` |
| `conversation.endRun` | that the run ended with no answer: it failed, or somebody stopped it | `conversation:end-run` |

`conversation` is no ninth verb. It is machinery, as [`job`](../JOBS.md) is.

- **Each step is recorded before it is taken.** The start before the model is asked, and the calls before any of them is run. A call whose recording is refused is not made.
- **An answer ends its run:** the turn that is the answer names it (`runId`), and no `conversation.endRun` is sent.
- **An application that starts again ends the runs it left open.** Nothing else will, and nothing in the record tells a run that is under way from one that was cut off.
- **What ran is stated as it is for any act,** in the `instrument` of the run's start and of the answer: a model and its settings, and the application.
- **No credential is recorded.** A call with an argument under a name a credential goes by is refused.

What each command must follow from, and how each is refused, is in [the Archivist's contract](../ARCHIVIST.md#conversations).

## Media types

[Media independence](../README.md#media-independence) means a resource can enter the record even when no viewer can render it.

What can be uploaded, authored and generated is declared per media type in [`definitions/tables/media_types/registry.ml`](../../definitions/tables/media_types/registry.ml). Any listed type can be uploaded. Generation targets the types the registry marks `generatable`. See [Media Types](https://github.com/xynolog/docs/blob/main/architecture/MEDIA-TYPES.md).

## Example

```typescript
// Upload
const { resourceId } = await xynolog.yield.resource({
  name: 'My Document',
  file: new File([content], 'doc.md'),
  format: 'text/markdown',
  storageUri: 'file://docs/doc.md',
});

// Add the file it was made from
await xynolog.yield.representation(resourceId, {
  file: new File([outline], 'doc.doc'),
  format: 'application/msword',
  rel: 'source',
  storageUri: 'file://docs/doc.doc',
});

// Generate from a gathered context. Awaiting gives the job's completion.
const done = await xynolog.yield.delegate({
  yields: 'resource',
  title: 'Generated Summary',
  storageUri: 'file://generated/summary.md',
  context: gatheredContext,
});
if (done.result && 'resourceId' in done.result) {
  console.log(done.result.resourceId);
}

// Have a worker read the text of a PDF's present bytes
const pdf = getPrimaryRepresentation(await xynolog.browse.resource(pdfId).fresh());
if (pdf?.checksum) {
  await xynolog.yield.delegateAnchoredText(pdfId, {
    yields: 'anchored-text',
    mediaType: 'application/pdf',
    contentChecksum: pdf.checksum,
  });
}
```

A question, and a model's answer to it:

```typescript
await xynolog.yield.message(conversationId, 't-1', {
  name: 'Where does it begin?',
  file: new File([question], 'question.md'),
  format: 'text/markdown',
});

const { resourceId: instructions } = await xynolog.yield.givenText({
  madeAs: 'instructions',
  file: new File([prompt], 'prompt.txt'),
});
const instrument = [{ name: 'gemma3:27b', provider: 'ollama', settings: { temperature: 0.2 } }];
await xynolog.conversation.startRun(conversationId, 'run-1', 't-1', 't-1', [instructions], undefined, instrument);

const answer = await model.ask(prompt, question);

await xynolog.yield.message(conversationId, 't-2', {
  name: 'In the hills',
  file: new File([answer], 'answer.md'),
  format: 'text/markdown',
  priorTurnId: 't-1',
  runId: 'run-1',
  instrument,
});
```

From the launcher: `xynolog yield --upload <file>`, and `xynolog yield --help` for generation.

## Where it is implemented

- The SDK namespace: [sdk/typescript/sdk/src/namespaces/yield.ts](https://github.com/xynolog/sdk/tree/main/typescript/sdk/src/namespaces/yield.ts)
- What records the events: [the Archivist](../ARCHIVIST.md), in [archivist/src/commands.rs](https://github.com/xynolog/images/tree/main/archivist/src/commands.rs)
- The Worker service, which runs the generation: [worker](https://github.com/xynolog/images/tree/main/worker/README.md), held to [WORKER-SERVICE.md](../WORKER-SERVICE.md#generation)
- The launcher verb: [cli/internal/launcher/verbs/yield.go](https://github.com/xynolog/cli/tree/main/internal/launcher/verbs/yield.go)
- The channels and their payloads: [definitions/tables/bus/registry.ml](../../definitions/tables/bus/registry.ml)
