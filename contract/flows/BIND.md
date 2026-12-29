# Bind

Bind says what a reference refers to. A reference is an annotation with the motivation `linking`: it marks a mention of something, such as a person or a place. Binding attaches the resource the mention is about. It is one of the four writing verbs, with [Yield](YIELD.md), [Mark](MARK.md) and [Frame](FRAME.md).

Finding what a reference could refer to is reading, and belongs to [Gather](GATHER.md) and [Match](MATCH.md). Bind is the write that follows.

## Operations

| SDK method | Returns | On the wire | Answered by |
|---|---|---|---|
| `bind.body` | nothing; it resolves when the change is recorded | `bind:update-body` | the archivist |

`bind.body` takes a resource, an annotation, and a list of operations on the annotation's body:

| Operation | Does |
|---|---|
| `add` | Adds an item. A link takes the place of the link the body holds |
| `remove` | Removes the first item equal to the one given |
| `replace` | Replaces `oldItem` with `newItem` |

What each does to a body, and when two items are the same, is `edit`'s to say
([ARCHIVIST.md § What each event changes](../ARCHIVIST.md#what-each-event-changes)). What follows here
comes of it.

## What it records

Bind has no event of its own. A body change is recorded as [`mark:body-updated`](MARK.md#what-it-records), and delivered to the clients viewing that resource with the annotation as it stands afterwards. A client holding the annotation updates it in place, with no second request.

## A reference, before and after

Unbound, a reference's body holds only the entity types of what it mentions:

```json
{
  "body": [
    { "type": "TextualBody", "value": "Person", "purpose": "tagging" }
  ]
}
```

Bound, it also holds the resource:

```json
{
  "body": [
    { "type": "TextualBody", "value": "Person", "purpose": "tagging" },
    { "type": "SpecificResource", "source": "<resourceId>", "purpose": "linking" }
  ]
}
```

A reference is bound three ways: by `bind.body` with a resource that exists, by [generating](YIELD.md) the resource it refers to (the knowledge base binds it when the new resource is created), or by composing the resource by hand and then binding.

## Rules

**The write is confirmed.** `bind.body` resolves when the archivist has recorded the change, and rejects with the failure if it could not.

**A reference holds one link.** Its body holds at most one `SpecificResource`. Adding a link the body does not hold puts it in place of the one it holds, so binding a bound reference binds it again, to the new resource alone. A link is the one the body holds when it has the same `source` and, if it names a `purpose`, the same `purpose`. So adding a link that differs from the held one only in naming another `purpose` replaces it, and the body holds the new one as it was sent; adding one with the same `source` that names no `purpose` changes nothing.

**Binding is reversible.** Removing the `SpecificResource` item returns the reference to its unbound state: no link it held before comes back. Both the binding and the unbinding stay in the log.

### Concurrent updates

Two participants updating the same annotation at nearly the same time produce two events. The log receives them in some order, and each operation runs against the body the previous event left:

- **`add`** is idempotent on equal items. Adding the same resource twice leaves one. Adding two different resources leaves the one added last: of concurrent binds to different targets, the last write wins, and the reference is linked to the target of the event the log received last.
- **`remove`** drops the first equal item if there is one. Two removes of the same item both succeed, and the second changes nothing. Removing a link that a later bind has replaced finds nothing to remove, and the reference keeps the later link.
- **`replace`** is keyed on `oldItem`. Of two concurrent replaces of the same item, the first applies and the second finds nothing to replace.

The protocol does not reject a second writer: of two binds to different targets, the one the log receives last is the reference's link.

## Example

```typescript
await xynolog.bind.body(resourceId, annotationId, [
  { op: 'add', item: { type: 'SpecificResource', source: targetResourceId, purpose: 'linking' } },
]);
```

From the launcher: `xynolog bind <resourceId> <annotationId> <targetResourceId>`, and `--unbind` to reverse it.

## Local signals

`bind.initiate` and `bind.reportBodyError` publish on the client's own bus and nowhere else. `bind:initiate` is how one viewer's interface says a binding should begin; it is not the write. See [react-ui's events](https://github.com/xynolog/docs/blob/main/builder/react-ui/EVENTS.md).

## Where it is implemented

- The SDK namespace: [sdk/typescript/sdk/src/namespaces/bind.ts](https://github.com/xynolog/sdk/tree/main/typescript/sdk/src/namespaces/bind.ts)
- How body operations are applied: [the Archivist's specification](../ARCHIVIST.md#what-each-event-changes), and [images/packages/rust/archivist-record/src/view.rs](https://github.com/xynolog/images/tree/main/packages/rust/archivist-record/src/view.rs)
- The channels and their payloads: [definitions/tables/bus/registry.ml](../../definitions/tables/bus/registry.ml)
