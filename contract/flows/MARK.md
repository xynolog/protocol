# Mark

Mark says something about a passage, a region or a span of time: a highlight, a comment, an assessment, a tag, or a reference to something. It also records facts about a resource itself: its entity types, and whether it is archived. It is one of the four writing verbs, with [Yield](YIELD.md), [Bind](BIND.md) and [Frame](FRAME.md).

Every mark is a [W3C Web Annotation](../W3C-WEB-ANNOTATION.md). A person and an AI agent produce the same annotation through the same operation, and the record tells them apart only by who it is attributed to.

Mark also records what a [conversation](YIELD.md#conversations) is called, which is no annotation.

## Operations

| SDK method | Returns | On the wire | Answered by |
|---|---|---|---|
| `mark.annotation` | the new annotation's id | `mark:create-request` | the archivist |
| `mark.delete` | nothing | `mark:delete` | the archivist |
| `mark.archive`, `mark.unarchive` | nothing | `mark:archive`, `mark:unarchive` | the archivist |
| `mark.updateEntityTypes` | nothing | `mark:update-entity-types` | the archivist |
| `mark.nameConversation` | nothing | `mark:name-conversation` | the archivist |
| `mark.delegate` | a delegation: the job, each time it changes, until it has ended | `job:create`, with job type `mark` | the dispatcher admits it; whoever takes it does it |

A worker commits what it detected with `mark:commit`, one request carrying a batch of annotations and the job they were made for.

## What it records

Each of these is appended to the event log. Each is delivered to the clients viewing its resource, and a conversation's name to everyone:

| Event | Records |
|---|---|
| `mark:added` | An annotation was created. The delivered event carries the annotation as it stands |
| `mark:removed` | An annotation was deleted |
| `mark:body-updated` | An annotation's body changed, by a list of add, remove and replace operations. The delivered event carries the annotation as it stands |
| `mark:entity-tag-added`, `mark:entity-tag-removed` | A resource gained or lost an entity type |
| `mark:archived`, `mark:unarchived` | A resource was archived or restored |
| `mark:conversation-named` | A conversation was named, in place of any name it had |

## Motivations

An annotation's `motivation` says why it was made, and decides its body:

| Motivation | Records | Body |
|---|---|---|
| `highlighting` | This passage matters | none |
| `commenting` | A note on the passage | the comment's text |
| `assessing` | A judgement of the passage | the assessment's text, or none: the text is optional |
| `tagging` | The passage's role in a structure | a category, and the id of the [tag schema](FRAME.md#tag-schemas) it belongs to |
| `linking` | The passage refers to something | entity types, and once [bound](BIND.md), the resource it refers to |

## Rules

**The emitter never names itself.** The knowledge base derives an annotation's `creator`, who asked for it, and its `generator`, who made it, from the verified identity of the request. For an annotation somebody makes for themselves they are the same. For a delegated annotation the creator is whoever the job was for, and the generator is the agent that did it. `wasAttributedTo` lists both.

**What it was made with is the emitter's to say.** Each of these requests but `job:create` can carry an `instrument`: a model and its settings, an application, a pen. It is recorded on the event as the emitter's own word, and an annotation shows the one it was made with. What a later change was made with is in the annotation's history. A delegation makes no annotation itself: what those of its job were made with is the worker's to say, on its `mark:commit`. See [What it was done with](../ARCHIVIST.md#what-it-was-done-with).

**What is made for a job cites the job, and the attempt at it.** A commit that names a job its sender does not hold, or an attempt that is over, [is refused](../ARCHIVIST.md#attribution). An annotation somebody makes by hand for a job they took names it too: `mark.annotation` takes the job's id and the attempt beside what the annotation says, as an upload does. One that names no job is its maker's own, and is not counted among what was made for the job.

**A delegation may be asked for before the resource has its text.** The job is accepted. While a job is making the text it waits for that one, as `pending`, and nobody has to ask again. Where none is yet, or none will be, a worker finds that there is no text: the job is tried once more, and then fails, and says why. See [What a claim passes over](../JOBS.md#what-a-claim-passes-over).

**A target is fixed at creation.** No event changes what an annotation points at. What an annotation can point at depends on the resource's media type: characters in text, a region on a page or an image, a span of a recording's time. See [W3C Selectors](../W3C-SELECTORS.md).

**A text target carries two selectors that agree.** A position and a quote, reconciled when the annotation is written, so the quote is exactly the text at that position.

**Creating and deleting never conflict.** Two participants annotating the same passage at once produce two annotations. Nothing is rejected and nothing merges.

**What is deleted while a job runs stays deleted.** The job's worker may send the same annotations again, and one that somebody has removed since the job was first assigned is passed over. A job asked for later can find it again.

**Body updates apply in the order the log received them.** The semantics of each operation under concurrency are in [Bind](BIND.md#concurrent-updates).

**Entity types on a resource are a diff.** `mark.updateEntityTypes` is given the current set and the wanted set, and the difference is recorded as individual added and removed events. It classifies a resource with types the vocabulary already has; adding a type to the vocabulary is [Frame](FRAME.md).

**A conversation has a title before it has a name.** Until it is named it is called what its first turn's message is. The name it has already is not recorded again.

**Delegation is a job.** `mark.delegate` has no channel of its own. How the job stands arrives on `job:announce`, matched by the job's id, and the annotations arrive as `mark:added` like any others. See [Jobs](../JOBS.md).

## Delegation

`mark.delegate` takes a resource and the params of a `mark` job. The params state the job's `motivation`, and each motivation takes its own params and no others:

| Motivation | Required | Optional |
|---|---|---|
| `highlighting` | | `instructions`, `density`, `sourceLanguage` |
| `commenting` | | `instructions`, `density`, `tone`, `language`, `sourceLanguage` |
| `assessing` | | `instructions`, `density`, `tone`, `language`, `sourceLanguage` |
| `linking` | `entityTypes` | `includeDescriptiveReferences`, `language`, `sourceLanguage` |
| `tagging` | `schemaId`, `categories` | `language`, `sourceLanguage` |

| Param | Says |
|---|---|
| `instructions` | What to look for, in the caller's words |
| `density` | How many annotations to aim for per 2000 words |
| `tone` | The voice the comments or assessments are written in. Each of the two motivations has its own set |
| `entityTypes` | The entity types to find mentions of. At least one |
| `includeDescriptiveReferences` | Whether a description that stands for an entity counts as a mention of it, beside its name |
| `schemaId`, `categories` | A tag schema, and the categories of it to tag with. At least one category |
| `language` | The language the annotations' own text is written in. BCP 47 |
| `sourceLanguage` | The language of the resource being read. BCP 47 |

The authority for both tables is `MarkJobParams`, written in [`mark_job_params.ml`](../../definitions/schemas/components/schemas/mark_job_params.ml), and the five schemas it names.

A job given a param its motivation does not take is refused when it is created, and so is one whose `entityTypes`, `categories` or `schemaId` is empty. A schema and the entity types must already be in the knowledge base's vocabulary, which is [Frame](FRAME.md)'s; a job that names one that is not is refused too. See [`job:create`](../JOBS.md#jobcreate).

A `mark` job's result is one of two ([`MarkJobResult`](../../definitions/schemas/components/schemas/mark_job_result.ml)). A job that did its work reports its counts, the same whatever its motivation: `found`, how many were proposed; and `errors`, how many of the proposed could not be anchored in the text, absent when none. A job whose resource could not be read reports a decline, with the reason. How many annotations the record holds of the job is not its worker's to say: it is the job's `made` ([JOBS.md](../JOBS.md)).

The whole document is read: a long one is processed in pieces sized to the model's limits, never truncated. How detection is done is the worker's: see [Detection](../WORKER-SERVICE.md#detection) and [the five kinds of mark job](../WORKER-SERVICE.md#the-five-kinds-of-mark-job).

## Example

```typescript
// Annotate by hand
const { annotationId } = await xynolog.mark.annotation({
  motivation: 'highlighting',
  target: {
    source: resourceId,
    selector: [
      { type: 'TextPositionSelector', start: 0, end: 11 },
      { type: 'TextQuoteSelector', exact: 'Hello World' },
    ],
  },
});

// Have an agent find the references
xynolog.mark.delegate(resourceId, {
  motivation: 'linking',
  entityTypes: ['Person', 'Organization'],
}).subscribe({
  next: (job) => console.log(job.status, job.progress),
  complete: () => console.log('Done'),
});
```

From the launcher: `xynolog mark --delegate <resourceId> --motivation linking --entity-type Person`.

## Local signals

`mark.request`, `mark.submit` and `mark.reportDeleteError` publish on the client's own bus and nowhere else. They coordinate one viewer's annotation interface and are not part of the wire protocol; a request and a submission name their resource, so only that resource's mark unit acts on them. A delegation, a cancel and a dismissal are asked of the resource's mark unit itself: `requestDelegate(params)`, `cancelPending()` and `dismissJob()`. See [react-ui's events](https://github.com/xynolog/docs/blob/main/builder/react-ui/EVENTS.md).

## Where it is implemented

- The SDK namespace: [sdk/typescript/sdk/src/namespaces/mark.ts](https://github.com/xynolog/sdk/tree/main/typescript/sdk/src/namespaces/mark.ts)
- What records the events: [the Archivist](../ARCHIVIST.md), in [images/packages/rust/archivist-answers/src/commands.rs](https://github.com/xynolog/images/tree/main/packages/rust/archivist-answers/src/commands.rs)
- The Worker service, which runs the detections: [worker](https://github.com/xynolog/images/tree/main/worker/README.md), held to [WORKER-SERVICE.md](../WORKER-SERVICE.md)
- The launcher verb: [cli/internal/launcher/verbs/mark.go](https://github.com/xynolog/cli/tree/main/internal/launcher/verbs/mark.go)
- The channels and their payloads: [definitions/tables/bus/registry.ml](../../definitions/tables/bus/registry.ml)
