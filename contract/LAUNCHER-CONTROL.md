# The launcher's control API

`xynolog control` serves the launcher's control API: a program drives the
launcher the way a person drives its commands. Desktop is its client. Each
method is one of the launcher's commands, run by the code the command runs;
what the command would print is the request's progress, and what it would
report is the request's result.

This document states the rules every launcher and every client keep. The
shapes are not stated here.
[`definitions/tables/control/methods.ml`](../definitions/tables/control/methods.ml)
names each method, whether it is exclusive and gives up its turn, the
notifications it may send, and the schema of its params and of its result,
each schema by its `$id`
(`https://xynolog.org/protocol/AboutParams.json`), never by its path; the
schemas beside it are the shapes, and each it names is one of them; the
`control` group of
[`definitions/tables/errors/codes.ml`](../definitions/tables/errors/codes.ml) is
why a request failed, the JSON-RPC code each is answered under, and whether
it is retryable; and
[`definitions/tables/control/rpc_codes.ml`](../definitions/tables/control/rpc_codes.ml)
is each JSON-RPC code the API answers with. `the consumer-owned generator`
generates the launcher's Go types and Desktop's TypeScript types from them,
and the schemas both sides validate against.

**How this document is held.** Each rule ends with *Held by* and what fails
when a launcher or a client breaks it: a case table, a census or a test, by
its path. A rule marked "Held by no case" is one nothing checks. Nothing
checks that a path named here exists. What becomes of a request, whatever it
asks for, is no numbered rule: [Requests and turns](#requests-and-turns) says
it, and what holds that.

## Framing

- **F1.** The API is JSON-RPC 2.0. Requests and the client's notifications
  arrive on stdin; answers and the launcher's notifications leave on stdout.
  Each message is one line of UTF-8 JSON. Nothing else is written to stdout:
  what an operation prints there or to stderr is its request's progress.
  *Held by `cli/cmd/xynoros/control_wire_test.go`.*
- **F2.** A line that is not JSON, or holds more than one JSON value, is
  answered with -32700 under a null id. A batch is answered with -32600 under
  a null id, since each request goes on a line of its own. So is a message that
  does not state `"jsonrpc": "2.0"` and a method, or that has a member JSON-RPC
  does not define.
  *Held by `definitions/tables/control/request_cases.ml`.*
- **F3.** A request's id is a string or an integer, and the string `"1"` and
  the integer `1` are two ids. A null id, a number written with a fraction or an
  exponent, or an integer past the bounds of
  [`request_id.ml`](../definitions/schemas/control/request_id.ml) names no
  request, so it is answered with -32600 under a null id. So is an id that is
  [in flight](#requests-and-turns), and that is looked at before the request's
  method and its params are.
  *Held by `definitions/tables/control/request_cases.ml`,
  `definitions/tables/control/sequence_cases.ml`.*
- **F4.** A method the API has none of is answered with -32601.
  *Held by `definitions/tables/control/request_cases.ml`.*

## Versions

- **V1.** Every request's params state `apiVersion`, the one string
  [`definitions/schemas/control/api_version.ml`](../definitions/schemas/control/api_version.ml) fixes. If the
  version is one the launcher does not speak, it answers with -32602, and the
  data's code is `control.unsupported-api-version`, with `supported` naming
  each version it does speak. A request that states no version is refused for
  its params (P1).
  *Held by `definitions/tables/control/request_cases.ml`.*
- **V2.** A client sends `launcher.about` first. Its answer gives the
  launcher's version, whether it is a development build, and the API versions
  it speaks. `launcher.about` is not exclusive and reads nothing of the
  machine.
  *Held by `cli/cmd/xynoros/control_wire_test.go`.*

## Params

- **P1.** A request's params are an object, and are held to its method's
  params schema before anything runs. If they fail it, the answer is -32602,
  the data's code is `control.invalid-params`, and `fields` names each fault
  as an RFC 6901 pointer into the params:
  - a member the schema does not take: the member's pointer;
  - a required member that is missing: the member's pointer;
  - a value that matches none of a `oneOf`'s forms: the `oneOf`'s own
    location, never the faults of each form;
  - any other fault: where it is.

  A client holds its own params to the same schemas before it sends them, and
  refuses what the launcher would refuse, naming the same fields. Each
  keyword that can refuse a value in the control schemas is one both sides
  locate a fault of.
  *Held by `definitions/tables/control/request_cases.ml`,
  `cli/internal/launcher/control_cases_test.go`,
  `desktop/electron/control-cases.test.ts`,
  `cli/internal/launcher/control_census_test.go`.*
- **P2.** A target is local or a codespace. A local target may name a root,
  and names no repository. A codespace target names its repository and no
  root. A request that names no target is resolved where the control server
  was started, as the command would resolve it standing there.
  *Held by `definitions/tables/control/request_cases.ml`.*

- **P3.** `identity.useradd` names one local root explicitly and creates an
  account only in that root's launcher-managed Keycloak realm. The supplied
  password travels only in the local control request; it is never included in
  progress, diagnostics, or launcher state. If the launcher generates a
  password, that secret appears only in the one result returned to the caller.
  The request refuses codespace targets and external identity providers.
  *Held by the method in `definitions/tables/control/methods.ml`, the schemas
  in `definitions/schemas/control/` and the handler in
  `cli/internal/launcher/control_ops.go`.*

- **P4.** `identity.users.list` names one local root explicitly and returns
  only each account's sign-in name, Xynolog identity and enabled state. It
  returns no passwords, tokens or profile secrets. Like `identity.useradd`,
  it refuses codespace targets and external identity providers.
  *Held by the method in `definitions/tables/control/methods.ml`, the schemas
  in `definitions/schemas/control/` and the handler in
  `cli/internal/launcher/control_ops.go`.*

- **P5.** `service.run` and `service.signal` name one local root explicitly,
  as identity's methods do: a run belongs to that knowledge base's stack, and
  a codespace's stack runs none. A run states its `environment`, `mounts`,
  `pathFirst` and `ports`, each empty when it has none, and names one of the
  seven Xynolog services
  ([`definitions/schemas/control/run_service.ml`](../definitions/schemas/control/run_service.ml), which the
  compiler holds to `definitions/tables/service_telemetry/telemetry.ml`'s).
  *Held by `definitions/tables/control/request_cases.ml`.*

- **P6.** A machine runs any number of workers, and each is named
  ([`definitions/schemas/stack/worker_name.ml`](../definitions/schemas/stack/worker_name.ml)).
  A worker here is one Worker service: a process, with an account of its own at
  each knowledge base it serves. What its account registers with the dispatcher
  as workers are the engines it runs there
  ([WORKER-SERVICE.md § The agent](./WORKER-SERVICE.md#the-agent)).
  `workers.list` answers those of this machine's document and those the
  knowledge bases registered here define; `workers.add` and `workers.remove`
  change the first alone. `workers.give` and `workers.withdraw` name one local
  root explicitly, as identity's methods do, and switch one worker on or off
  there. A worker somebody adds is off at each knowledge base that has started
  before. A worker that is off has its account there locked, not deleted, so it
  is the same worker in the record when it is switched on again. At an issuer
  somebody else runs, that is theirs to do. Where the stack runs, a worker that
  is switched off there, or removed, stops first. Then the launcher says that
  its account runs no workers any more, and lets go of each job the answer shows
  it to hold ([JOBS.md § `job:register-workers`](./JOBS.md#jobregister-workers)),
  since nobody else can end one. Then the account is locked. No answer holds a
  worker's key or a provider's.
  *Held by `definitions/tables/control/request_cases.ml` for the params; for
  what is done, by no case.*

- **P7.** `worker`, in the params of `stack.start`, `stack.stop` and
  `logs.follow`, is that one worker. The service `worker` is every worker of
  the machine, and the two together contradict each other, which is refused
  with `control.invalid-request`. A service row of a snapshot and a line of a
  log whose role is `worker` state which worker theirs is.
  *Held by `definitions/tables/control/request_cases.ml` for the params; for
  what is done, by no case.*

- **P8.** `identity.workers.list`, `identity.workers.grant` and
  `identity.workers.revoke` are for the workers other people run. Each names
  one local root explicitly, and refuses codespace targets and external
  identity providers, as `identity.useradd` does. A grant takes the public
  half of the worker's key; a private key is refused, and appears in no
  progress, diagnostic or launcher state. This machine's own workers are not
  among those listed, and a grant or a revocation that names one is refused.
  `identity.users.list` lists people alone, and no worker.
  *Held by `definitions/tables/control/request_cases.ml` for the params; for
  what is done, by no case.*

## Answers and errors

- **E2.** If an operation fails, the answer is -32000, with data that holds to
  [`definitions/schemas/control/error_data.ml`](../definitions/schemas/control/error_data.ml). The data has a code
  from the `control` group of `definitions/tables/errors/codes.ml`, says whether the request is
  `retryable`, and has these members where they apply:
  - `fields`, for the params at fault;
  - `choices`, every target that `control.target-ambiguous` could mean;
  - `supported`, the versions the launcher speaks;
  - `mayStillRun`, for every request that was cancelled: whether its operation
    had begun.

  The message is the command line's own refusal, as it would print it. Each
  control code is answered under the code its `rpc` names: -32602 for
  `control.invalid-params` and `control.unsupported-api-version`, -32000 for
  every other.
  *Held by `cli/internal/launcher/control_census_test.go`.*
- **E3.** A request is `retryable` when it can succeed if it is sent again,
  unchanged, after something outside it changes. Examples: a stack that is not
  recorded, a start in progress elsewhere, a runtime or dependency that is
  missing, a knowledge base, issuer or forward that does not answer,
  unreadable state, a stack still
  recorded that must stop first, a sign-in that failed, or the launcher's own
  failure. Each control code's `retryable` in `definitions/tables/errors/codes.ml` says whether it is,
  and the data's `retryable` is that code's.
  *Held by `definitions/tables/control/request_cases.ml` for a refusal of params; for
  an operation's failure, by no case.*
- **E4.** The launcher holds each message it sends to its schema. A result or
  an error's data that does not hold is never sent. The request is answered
  with -32603 and the code `control.failed`, and stderr says what did not
  hold. A notification that does not hold is not sent, and stderr says so. A
  handler that panics is answered with -32603 and the code `control.failed`.
  An answer under -32603 is never retryable, though `control.failed` under
  -32000 is: the same request fails the same way.
  *Held by `cli/internal/launcher/control_ops_test.go`.*
- **E5.** A client holds every result, every error's data and every
  notification it receives to the same schemas. On a mismatch it fails
  loudly: it does not use the message, and it does not fill in what is
  missing. An answer under a null id is about no request. A client takes it as
  its own mistake, and fails as loudly.
  *Held by `desktop/electron/control-client.test.ts`; for an answer under a null
  id, by no case.*

## Progress

- **O1.** While a request runs, the launcher sends `notifications/progress`
  for it, one per line the command would print, without colour, if its
  method's `sends` (`definitions/tables/control/methods.ml`) lists it. The kind is
  how the command would print the line: narration (`log`, `note`), an outcome
  (`ok`, `warn`, `fail`), a heading (`banner`, `section`), a timestamp
  (`stamp`), or a runtime command about to run (`command`).
  *Held by `cli/internal/launcher/control_census_test.go`.*
- **O2.** If an exclusive request's operation prints directly to stdout or
  stderr, rather than through the launcher's narration, each line becomes that
  request's progress, with the kind `output`. A line printed between requests
  is a diagnostic on the launcher's stderr.
  *Held by no case.*
- **O4.** Progress is the person's view of a request, and a client may show
  it or not. A client never reads a fact out of a progress line: what a client
  acts on is in a result.
  *Held by no case.*

## Requests and turns

A request that the launcher takes runs an operation, which is what its method
does. An exclusive method's operation waits for its turn first. A request that is
refused for its method, its version or its params (F4, V1, P1) is not taken: that
refusal, under its own id, is its one answer, and nothing here is about it. What
becomes of each request that is taken, and of its operation, is written in Lean, in
[`lean/`](../lean/README.md), and shown here as it is there: a page that shows it
otherwise is refused. To follow it takes no Lean:

- `l[n]?` is what the list `l` has at `n`, counted from 0, if it has anything
  there. `l.set n a` is `l` with `a` there. `++` joins two lists.
- `{ s with work := w }` is `s` with `w` for its `work`, and all else as it was.
- A step whose `guard` isn't so can't happen.

**What is said of a request.**

```lean
/-- What an answer says: that the operation ended, or that the request was cancelled, and whether its
operation may still run. -/
inductive Answer where
  | ended
  | cancelled (mayStillRun : Bool)
  deriving DecidableEq

/-- A line about the request `n`, of those the launcher took, counted from 0. The line itself has only
the `id`. A request under an `id` that is in flight is not taken, and is `refused` under no `id`. -/
inductive Line where
  | asked (n : Nat) (id : String)
  | told (n : Nat) (id : String)
  | answered (n : Nat) (id : String) (answer : Answer)
  | refused
  deriving DecidableEq

structure Call where
  id : String
  answered : Bool
  deriving DecidableEq

/-- Each request the launcher took, and each line, in the order they came. -/
structure Calls where
  calls : List Call := []
  lines : List Line := []
  deriving DecidableEq

/-- The request in flight under `id`: the launcher took it, and has not answered it. -/
def Calls.inFlight (c : Calls) (id : String) : Option Nat :=
  c.calls.findIdx? fun call => call.id = id ∧ call.answered = false

/-- A request comes. It is refused where one is in flight under its `id`. -/
def Calls.ask (c : Calls) (id : String) : Calls :=
  if (c.inFlight id).isSome then { c with lines := c.lines ++ [.refused] }
  else {
    calls := c.calls ++ [{ id := id, answered := false }]
    lines := c.lines ++ [.asked c.calls.length id] }

/-- The launcher says something of the request `n`: nothing, once it is answered. -/
def Calls.tell (c : Calls) (n : Nat) : Calls :=
  match c.calls[n]? with
  | some { id, answered := false } => { c with lines := c.lines ++ [.told n id] }
  | _ => c

/-- The launcher answers the request `n`, unless it has. -/
def Calls.answer (c : Calls) (n : Nat) (answer : Answer) : Calls :=
  match c.calls[n]? with
  | some { id, answered := false } => {
    calls := c.calls.set n { id := id, answered := true }
    lines := c.lines ++ [.answered n id answer] }
  | _ => c
```

An `asked` line is the client's request. A `told` line is any notification from
the launcher about one, and an `answered` line is its answer. A `refused` line
has the code -32600, and a null id (F3).

**What becomes of its operation.**

```lean
/-- What a request's operation does. It waits for its turn. It runs, and holds the turn or doesn't. It
has ended. Or it never runs, since its request was cancelled as it waited. -/
inductive Work where
  | waits
  | runs (holdsTurn : Bool)
  | ended
  | never
  deriving DecidableEq

def Work.isRunning : Work → Bool
  | .runs _ => true
  | _ => false

/-- The requests, what the operation of each does, and whether the launcher reads no more. -/
structure Server where
  calls : Calls := {}
  work : List Work := []
  closed : Bool := false
  deriving DecidableEq

/-- What can happen. The client asks, cancels a request, or closes the launcher's stdin, which SIGINT and
SIGTERM do too. An operation begins, says something of itself, gives up its turn, or ends. -/
inductive Step where
  | ask (id : String) (exclusive : Bool)
  | cancel (id : String)
  | close
  | begin (n : Nat)
  | tell (n : Nat)
  | giveUpTurn (n : Nat)
  | finish (n : Nat)

/-- Whether the operation `n` is next: it waits, none holds the turn, and none that came before it
waits. -/
def Server.isNext (s : Server) (n : Nat) : Bool :=
  s.work[n]? = some .waits ∧ .runs (holdsTurn := true) ∉ s.work ∧ .waits ∉ s.work.take n

/-- Whether the operation `n` runs. -/
def Server.runs (s : Server) (n : Nat) : Bool := s.work[n]?.any Work.isRunning

/-- The request `n` is cancelled, and so answered at once. Its operation never runs where it waits, and
goes on where it runs. -/
def Server.cancel (s : Server) (n : Nat) : Server :=
  if s.work[n]? = some .waits then { s with
    calls := s.calls.answer n (.cancelled (mayStillRun := false))
    work := s.work.set n .never }
  else { s with calls := s.calls.answer n (.cancelled (mayStillRun := true)) }

/-- The server after a step, or none where that can't happen. -/
def Server.step (s : Server) : Step → Option Server
  | .ask id exclusive => do
    guard (s.closed = false)
    if (s.calls.inFlight id).isSome then some { s with calls := s.calls.ask id }
    else some { s with
      calls := s.calls.ask id
      work := s.work ++ [if exclusive then .waits else .runs (holdsTurn := false)] }
  | .cancel id => do
    guard (s.closed = false)
    match s.calls.inFlight id with
    | some n => some (s.cancel n)
    | none => some s
  | .close => do
    guard (s.closed = false)
    some { (List.range s.work.length).foldl Server.cancel s with closed := true }
  | .begin n => do
    guard (s.isNext n)
    some { s with work := s.work.set n (.runs (holdsTurn := true)) }
  | .tell n => do
    guard (s.runs n)
    some { s with calls := s.calls.tell n }
  | .giveUpTurn n => do
    guard (s.work[n]? = some (.runs (holdsTurn := true)))
    some { s with work := s.work.set n (.runs (holdsTurn := false)) }
  | .finish n => do
    guard (s.runs n)
    some { s with
      calls := s.calls.answer n .ended
      work := s.work.set n .ended }

/-- Whether the launcher exits: it reads no more, and no operation runs. -/
def Server.exits (s : Server) : Bool := s.closed ∧ ¬ s.work.any Work.isRunning
```

An operation that `isNext` begins at once, and nothing else has to happen first.
Whether a request is `exclusive`, and whether its operation gives up its turn
before it ends, its method's row says in
[`methods.ml`](../definitions/tables/control/methods.ml), and its `docs` when.

**What follows from these steps,** whichever happen, and in whatever order they
can:

| What is so | Proved as |
|---|---|
| **A request has one answer once it is answered, and none before.** | `answered_once` |
| **Once a request is answered, nothing more is said of it,** whatever its operation says. | `nothing_after_the_answer` |
| **What the launcher says of a request it took is about the last one it took under that `id`.** So a client that uses an `id` again only once it has read the answer can go by the `id` alone. | `id_is_enough` |
| **One operation holds the turn at a time.** | `one_turn` |
| **Turns are given in the order the requests came.** | `in_order` |
| **A request with no answer yet waits for its turn, or its operation runs.** | `open_goes_on` |
| **Nobody waits for nothing.** Where an operation waits and none holds the turn, one of those that wait is next. | `somebody_is_next` |
| **A request that is cancelled as it waits never runs,** whatever comes after. | `cancelled_as_it_waits` |
| **An operation that runs goes on until it ends, and holds its turn until then or until it gives it up.** Cancelling its request doesn't stop it, nor does closing the launcher's stdin. | `runs_to_its_end` |
| **A cancelled answer says `mayStillRun: false` where the operation never runs, and `true` where it had begun.** | `says_if_it_ran` |
| **Once the launcher reads no more, every request it took has its answer, and none waits.** | `closing_answers_all` |
| **From then on nothing begins, and the launcher exits when what runs has ended.** No step leaves more running than before, and an operation that ends leaves one fewer. | `closing_ends` |

[`sequence_cases.ml`](../definitions/tables/control/sequence_cases.ml) gives
requests and what operations do, a step at a time, each with what comes of it.
[`lean_sequence_cases.ml`](../definitions/tables/control/lean_sequence_cases.ml)
has more, which Lean writes for the ways that a step could be wrong in one place
and that no case there would show, where a sequence can show them.
*Held by both, `cli/internal/launcher/control_sequences_test.go` and
`cli/cmd/xynoros/control_wire_test.go`.*

- **C3.** Each turn ends with the server back in the directory it was started
  in, so one request's start in a root does not move where the next request
  resolves.
  *Held by no case.*

## Cancellation

- **K1.** A client cancels a request by sending `notifications/cancelled` with
  its id. A cancelled answer is `control.cancelled`. A notification is never
  answered, and neither is a notification the API does not define.
  *Held by `definitions/tables/control/request_cases.ml`.*
- **K2.** A start cannot be stopped partway. Cancelled once it has begun, it
  goes on to its end, and nothing it started is stopped. A client that wants the
  stack gone sends `stack.stop` next, which waits for the start's turn to end.
  *Held by no case.*
- **K3.** `logs.follow` sends `notifications/log` for each line a service
  writes. A follow that the client cancels is answered with
  `control.cancelled`. A follow whose every source ends of its own accord is
  answered with its result.
  *Held by no case.*

## Shutdown

- **S1.** SIGINT and SIGTERM do what the end of stdin does. The launcher exits
  with status 0, or with status 1 if reading stdin failed.
  *Held by `cli/internal/launcher/control_sequences_test.go`; that the launcher
  takes the signals themselves, by no case.*
- **S2.** A client that quits cancels its requests, closes the launcher's
  stdin, and waits a bounded time for it to exit before it kills it.
  *Held by `desktop/electron/control-client.test.ts`.*

## Runs

`service.run` runs one instance of one of a knowledge base's own services,
once, so that a program can hold the service to Protocol: the conformance
harness starts, stops, crashes and misconfigures a service through it, and
reads the service's exit and every line it writes. It is not how a stack runs
a service: `stack.start` does that, supervised, on the documents the launcher
writes. `service.signal` signals a run's instance, and `service.host` says the
address an instance and this machine meet at.

- **R1.** A run is unsupervised. Its instance's image runs without the
  supervisor (`XYNOLOG_SUPERVISE` is not set), is never restarted, and is not
  waited on for its health: the run's answer is its instance's exit, and its
  `exitCode` is the service's own. A program that needs it serving asks its
  health itself.
  *Held by no case.*
- **R2.** An instance runs the image the target's stack documents name for
  the service, with the launcher's checks of that image, as a start would.
  It is given the image's own environment and the run's `environment`, and
  nothing of the launcher's: no service account, no OTLP endpoint. With a
  `document`, the text is written as it is at the path the image's own
  arguments name, and `notifications/serviceStarted` says that path; `args`
  replaces the image's arguments to its program, and `pathFirst` the front
  of its PATH.
  *Held by no case.*
- **R3.** An instance's `ports` are published at the same numbers on the host
  address `service.host` names for the runtime, and the instance reaches this
  machine's listeners at that address. A document names that address for
  each of this machine's services it is to reach, and a caller reaches the
  instance there.
  *Held by no case.*
- **R4.** Each of a run's `mounts` and `pathFirst` directories is mounted
  read-write at its own path, and the instance runs as the launcher's own
  user, so that a file it writes there is the caller's to read, change and
  remove between runs.
  *Held by no case.*
- **R5.** Each value of a run's `environment`, and its `document`, enters the
  launcher's list of secret values (Z1) when the request is read, so that
  neither appears in progress, in an error's message or in a diagnostic.
  `notifications/serviceOutput` carries each line as the instance wrote it:
  the instance holds none of the launcher's secrets (R2), and what it writes
  of the caller's is the caller's to read.
  *Held by no case.*
- **R6.** `service.run` is exclusive until its instance's container runs,
  then gives up its turn. It sends `notifications/serviceStarted` once,
  then `notifications/serviceOutput` for every line the instance writes,
  each with the stream it was on, and is answered when the instance exits,
  after the last of them. An instance's name is unique among the
  target's instances that run on this machine: a run of a name in use is
  refused with `control.instance-in-use`, whichever control server or
  command runs it. `service.signal` of an instance that has exited, whose
  run is not yet answered, is answered with `delivered: false`; of a name
  with no run in flight, it is refused with `control.instance-not-found`.
  *Held by no case.*
- **R7.** A cancelled run's instance is sent SIGTERM, and SIGKILL if it has
  not exited 30 seconds later, and the run is answered with
  `control.cancelled`. When the control server shuts down (S1), each run in
  flight is cancelled so. An instance a launcher left running (a control
  server that was killed) is removed by `stack.stop` of its target, which
  stops and removes each of the target's instances with its stack.
  *Held by no case.*
- **R8.** What a client acts on of a run is in its notifications and its
  answer: the document's path, the instance's lines, its exit code and how
  long it ran. None is read out of progress (O4).
  *Held by no case.*

## stdin and the person

- **I1.** An operation that would ask a person something reads end of file
  instead: stdin is the protocol's, and nothing an operation reads comes from
  it. Each such operation does what its command does when nobody answers.
  The only thing the API passes to a person is a sign-in's device code, in
  `notifications/userAction`.
  *Held by no case.*
- **I2.** A deletion needs confirmation. A request for `stack.stop` that asks
  to `delete` without `deleteConfirmed` is refused with
  `control.confirmation-required`. A request that states `deleteConfirmed`
  without `delete` is refused with `control.invalid-request`.
  *Held by `cli/internal/launcher/control_ops_test.go`.*

## Secrets

- **Z1.** No line the launcher sends carries a secret value it holds. This
  covers progress, log records, error messages and the diagnostics on stderr.
  Each value enters the launcher's list when the launcher reads or writes it:
  - a custody read or write;
  - a secret provider's answer;
  - a secret in the environment;
  - a password it generated;
  - a sign-in's tokens;
  - a run's environment values and its document, which never reach its
    instance's output lines (R5).

  Each value on the list is replaced wherever it appears, the longest first.
  A value shorter than eight characters is not replaced, since replacing it
  would mangle ordinary text, and every value the launcher generates is far
  longer.
  *Held by `cli/internal/launcher/control_units_test.go`.*
- **Z2.** No result carries a token. A session is described, never handed
  over. A sign-in's device code goes in `notifications/userAction` and nowhere
  else: not in progress, not in a log record, not in a diagnostic.
  *Held by `definitions/schemas/control/session.ml`.*

## The command line and the API

- **L1.** [`definitions/tables/control/cli.ml`](../definitions/tables/control/cli.ml) states, for each option
  of each command the API covers, one of three things:
  - the params field or fields it becomes;
  - the method it selects;
  - why it has no place in the API.

  Each command's options, as its parser reads them, are the table's options.
  Each field the table names is a member of its method's params. Each field
  that becomes a flag of `start` or `stop` reaches that flag in the command
  line a request is turned into. A new option fails the census until the
  table says what it is.
  *Held by `cli/internal/launcher/control_census_test.go`.*
- **L2.** `roots.init` creates and registers a new local knowledge base by
  running `xynolog init` with explicit params and `--yes`. Its caller states
  the destination directory and permanent did:web domain. The method never
  overwrites an existing KB and does not expose template copying, `--force`,
  or `--no-git`.
  *Held by `definitions/tables/control/cli.ml`.*
- **L3.** The API reports what the command reports. It differs from the
  command line in two places, both so that a client is never left to guess:
  - `status.snapshot` reports a stack that is starting, marked `starting`,
    where `xynolog status --root` refuses to report it;
  - `auth.login` with a valid stored session is refused with
    `control.already-signed-in`, where `xynolog login` signs in again.
  *Held by no case.*
