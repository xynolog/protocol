(* corpus.exe: the compiler holds the conformance corpus (Corpus), given as
   values, to its schema and to the spec, as definitions/ writes it. A corpus
   of one case per layer is accepted, and each change below to one of its
   cases is refused with the refusal it names, among those it gives. Each
   case is written as its file would hold it and read through the case's
   model; what the model cannot hold, Corpus.of_json refuses as it reads the
   JSON. *)

let failures = ref 0

let fail fmt =
  Printf.ksprintf
    (fun message ->
      prerr_endline message;
      incr failures)
    fmt

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

(* A case of each layer, each what its layer reads. *)
let wire =
  {|{"about": "a", "source": "s", "steps": [{"wire": "POST /bus/emit", "status": 202}, {"backend": "listen", "with": {"channels": ["mark:added"]}}, {"frame": "mark:added", "is": {}}]}|}

let live =
  {|{"about": "a", "source": "s", "tier": "fleet", "steps": [{"observe": {"query": "resource"}, "as": "one"}, {"fetch": "browse:resource-requested", "as": "first"}, {"fetch": "GET /resources/{id}/annotations"}]}|}

let held =
  {|"jobId": "job-1", "jobType": "mark", "resourceId": {"$var": "r1"}, "params": {"$var": "_"}, "attempt": 1, "completedUnits": [], "unitCursors": {}, "retryCount": 0|}

let claimed row =
  Printf.sprintf
    {|{"about": "a", "source": "s", "steps": [{"driver": "claim", "returns": {}}, {"claimed": {%s}}]}|}
    row

let described = {|, "description": {"motivation": "highlighting"}|}
let worker = claimed (held ^ {|, "maxRetries": 3|} ^ described)
let base = [ (Places.Wire, wire); (Live, live); (Worker, worker) ]

let layer_name : Places.layer -> string = function
  | Wire -> "wire"
  | Live -> "live"
  | Worker -> "worker"

(* The case [name] of [layer] [text] states, as the case's model reads it. *)
let read layer name text =
  match
    Decode.run ~file:name (Yojson.Safe.from_string text) Corpus.Case.decode
  with
  | Ok case -> { Corpus.layer; name; case; json = Corpus.Case.encode case }
  | Error e ->
      failwith
        (Printf.sprintf "the %s case %s is no case: %s" (layer_name layer) text
           (Decode.error_to_string e))

(* The corpus of [base], each layer's case [changed] where it names one: none
   for a layer that holds no case, or the case [name] that text states. *)
let corpus ?(name = "a-case") changed =
  List.filter_map
    (fun (layer, text) ->
      match List.assoc_opt layer changed with
      | None -> Some (read layer "a-case" text)
      | Some changed -> Option.map (read layer name) changed)
    base

let refusals cases =
  List.map Decode.error_to_string (Corpus.refusals spec cases)

let refused ~why ?name layer text expected =
  let found = refusals (corpus ?name [ (layer, Some text) ]) in
  if not (List.mem expected found) then (
    fail "A corpus whose %s case %s was not refused with:\n  %s\nbut with:"
      (layer_name layer) why expected;
    List.iter (Printf.eprintf "  %s\n") found)

let accepted ~why layer text =
  match refusals (corpus [ (layer, Some text) ]) with
  | [] -> ()
  | found ->
      fail "A corpus whose %s case %s was refused:" (layer_name layer) why;
      List.iter (Printf.eprintf "  %s\n") found

(* JSON the case's model cannot hold, which [Corpus.of_json] refuses with
   [expected], among the refusals it gives. *)
let unread ~why text expected =
  match
    Corpus.of_json spec Wire ~name:"a-case" (Yojson.Safe.from_string text)
  with
  | Ok _ -> fail "A case that %s was read" why
  | Error errors ->
      let found = List.map Decode.error_to_string errors in
      if not (List.mem expected found) then (
        fail "A case that %s was not refused with:\n  %s\nbut with:" why
          expected;
        List.iter (Printf.eprintf "  %s\n") found)

let at layer = Places.file (Case (layer, "a-case"))

let () =
  (match refusals (corpus []) with
  | [] -> ()
  | found ->
      fail "The corpus of one case per layer was refused:";
      List.iter (Printf.eprintf "  %s\n") found);
  (let found = refusals (corpus [ (Live, None) ]) in
   let expected = "conformance/sdk/live: /: holds no case" in
   if not (List.mem expected found) then (
     fail
       "A corpus that holds no live case was not refused with:\n  %s\nbut with:"
       expected;
     List.iter (Printf.eprintf "  %s\n") found));
  refused ~why:"is named otherwise than in kebab case" ~name:"A_case" Wire wire
    "conformance/sdk/wire/A_case.json: /: is not named in kebab case";
  unread ~why:"states a member a case has none of"
    {|{"about": "a", "source": "s", "steps": [{"quiet": 1}], "name": "x"}|}
    (at Wire ^ ": /name: is a member the schema does not state");
  unread ~why:"has a step of no kind"
    {|{"about": "a", "source": "s", "steps": [{"wait": 1}]}|}
    (at Wire ^ ": /steps/0: is none of the oneOf");
  refused ~why:"has no steps" Wire
    {|{"about": "a", "source": "s", "steps": []}|}
    (at Wire ^ ": /steps: has fewer than 1 items");
  refused ~why:"expects an operation both to return and to fail" Worker
    {|{"about": "a", "source": "s", "steps": [{"driver": "claim", "returns": {}, "fails": {}}]}|}
    (at Worker ^ ": /steps/0: is none of the oneOf");
  List.iter
    (fun (a, b) ->
      refused
        ~why:(Printf.sprintf "settles an operation with both %s and %s" a b)
        Worker
        (Printf.sprintf
           {|{"about": "a", "source": "s", "steps": [{"driver": "claim", "as": "c"}, {"settles": "c", "%s": %s, "%s": %s}]}|}
           a
           (if a = "abandoned" then "true" else "{}")
           b
           (if b = "abandoned" then "true" else "{}"))
        (at Worker ^ ": /steps/1: is none of the oneOf"))
    [ ("returns", "fails"); ("returns", "abandoned"); ("fails", "abandoned") ];
  refused ~why:"names an operation the gateway does not declare" Wire
    {|{"about": "a", "source": "s", "steps": [{"wire": "POST /bus/shout"}]}|}
    (at Wire
   ^ ": /steps/0/wire: names the operation POST /bus/shout, which the \
      gateway's document does not declare");
  refused ~why:"scripts an answer to an operation the gateway does not declare"
    Wire
    {|{"about": "a", "source": "s", "steps": [{"backend": "refuse", "with": {"wire": "GET /nowhere", "status": 503, "times": 1}}]}|}
    (at Wire
   ^ ": /steps/0/with/wire: names the operation GET /nowhere, which the \
      gateway's document does not declare");
  refused ~why:"listens on a channel the registry does not have" Wire
    {|{"about": "a", "source": "s", "steps": [{"backend": "listen", "with": {"channels": ["mark:shouted"]}}]}|}
    (at Wire
   ^ ": /steps/0/with/channels/0: names the channel mark:shouted, which the \
      bus registry does not have");
  refused ~why:"reads a frame of a channel the registry does not have" Wire
    {|{"about": "a", "source": "s", "steps": [{"frame": "mark:shouted", "is": {}}]}|}
    (at Wire
   ^ ": /steps/0/frame: names the channel mark:shouted, which the bus registry \
      does not have");
  refused ~why:"expects a request no operation of the registry asks" Live
    {|{"about": "a", "source": "s", "tier": "fleet", "steps": [{"fetch": "browse:nothing-requested", "as": "x"}]}|}
    (at Live
   ^ ": /steps/0/fetch: names the request browse:nothing-requested, which no \
      operation of the bus registry asks");
  refused ~why:"expects a read the gateway does not declare" Live
    {|{"about": "a", "source": "s", "tier": "fleet", "steps": [{"fetch": "GET /nowhere"}]}|}
    (at Live
   ^ ": /steps/0/fetch: names the read GET /nowhere, which the gateway's \
      document does not declare");
  refused ~why:"states no tier" Live
    {|{"about": "a", "source": "s", "steps": [{"quiet": 1}]}|}
    (at Live ^ ": /: is a live case, and states no tier");
  refused ~why:"states a tier" Wire
    {|{"about": "a", "source": "s", "tier": "fleet", "steps": [{"quiet": 1}]}|}
    (at Wire ^ ": /tier: states a tier, which only a live case has");
  refused ~why:"has a wire step" Live
    {|{"about": "a", "source": "s", "tier": "fleet", "steps": [{"wire": "POST /bus/emit"}]}|}
    (at Live
   ^ ": /steps/0: is a wire step: a live case accounts for the wire with fetch \
      and scopes");
  refused ~why:"observes" Wire
    {|{"about": "a", "source": "s", "steps": [{"observe": {"query": "resource"}, "as": "one"}]}|}
    (at Wire
   ^ ": /steps/0: is an observation, which this directory's cases have none of"
    );
  refused ~why:"hears what a worker reports" Wire
    {|{"about": "a", "source": "s", "steps": [{"stalled": "job-1"}]}|}
    (at Wire
   ^ ": /steps/0: is what a worker reports, which this directory's cases have \
      none of");
  refused ~why:"expects a claimed row without a member of the record" Worker
    (claimed (held ^ described))
    (at Worker
   ^ ": /steps/1/claimed: lacks maxRetries, a member of ConformanceHeldJob");
  refused ~why:"expects a claimed row without the held job's description" Worker
    (claimed (held ^ {|, "maxRetries": 3|}))
    (at Worker
   ^ ": /steps/1/claimed: lacks description, a member of ConformanceHeldJob");
  refused
    ~why:
      "expects a claimed row whose description holds what the dispatcher adds"
    Worker
    (claimed
       (held
      ^ {|, "maxRetries": 3, "description": {"resourceId": "r", "motivation": "highlighting"}|}
       ))
    (at Worker ^ ": /steps/1/claimed/description: is none of the oneOf");
  refused ~why:"expects a claimed row with a member the record has not" Worker
    (claimed (held ^ {|, "maxRetries": 3, "annotationId": "a"|} ^ described))
    (at Worker
   ^ ": /steps/1/claimed/annotationId: is no member of ConformanceHeldJob");
  refused ~why:"expects a claimed row with a value its member's schema refuses"
    Worker
    (claimed (held ^ {|, "maxRetries": -1|} ^ described))
    (at Worker ^ ": /steps/1/claimed/maxRetries: is less than 0");
  refused ~why:"overrides a timing client/timing.json fixes" Wire
    {|{"about": "a", "source": "s", "steps": [{"driver": "open", "with": {"timing": {"reconnectMs": 50, "emitTimeoutMs": 50}}}]}|}
    (at Wire
   ^ ": /steps/0/with/timing/emitTimeoutMs: overrides emitTimeoutMs, which \
      client/timing.json does not let a caller override");
  refused ~why:"marks a payload turned away on a directive that is no emit" Wire
    {|{"about": "a", "source": "s", "steps": [{"backend": "listen", "with": {"channels": ["mark:added"]}, "turnedAway": "refused"}]}|}
    (at Wire
   ^ ": /steps/0/turnedAway: marks a payload turned away on a directive that \
      is no emit: only an emit hands a client a payload");
  refused ~why:"overrides a timing a worker does not read" Worker
    {|{"about": "a", "source": "s", "steps": [{"driver": "open", "with": {"timing": {"reconnectMs": 50, "searchDebounceMs": 50}}}]}|}
    (at Worker
   ^ ": /steps/0/with/timing/searchDebounceMs: overrides searchDebounceMs, \
      which client/timing.json does not let a worker case override: only a row \
      of the transport's or the client's record or a member of ClaimOptions");
  accepted ~why:"overrides a timing a worker reads" Worker
    {|{"about": "a", "source": "s", "steps": [{"driver": "open", "with": {"timing": {"reconnectMs": 50, "jobClaimTimeoutMs": 50, "jobAskAgainMs": 50}}}]}|};
  accepted ~why:"overrides a timing a caller may" Wire
    {|{"about": "a", "source": "s", "steps": [{"driver": "open", "with": {"timing": {"reconnectMs": 50, "emitRetry": {"attempts": 2, "initialDelayMs": 1, "maxDelayMs": 2}}}}]}|};
  if !failures > 0 then exit 1;
  print_endline
    "The compiler holds the conformance corpus, given as values, to its \
     schema, refusing a layer that holds no case, a case named otherwise than \
     in kebab case, no steps, an outcome both returned and failed, a settling \
     of two kinds; to the spec, refusing an operation the gateway does not \
     declare, a channel or a request the registry does not have, a live case \
     without its tier or another with one, a step of another layer, a timing \
     overridden that no caller may or a worker case's that no worker reads, a \
     payload turned away on a directive that is no emit, and a claimed row \
     that is not the record a driver's claimed line carries, the held job's \
     description among its members; and reading a case as JSON, it refuses a \
     member or a step of no kind"
