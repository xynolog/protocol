(* The job protocol agrees with itself. It is stated in three places that a
   second implementation reads instead of the code: the Job schemas, the
   storage layout (jobs/storage.json) and the dispatcher's and a worker's
   configuration documents. Each restates a fact another owns:

   - JobCancelRequest is exactly one required [jobId], a JobId, beside its
     emitter's [_userId]: a cancellation names one job, and selects no other
     way;
   - a job description, a job:queued, a filter and a completion are each told
     apart by exactly JobType, a mark job's parameters by exactly Motivation,
     and a yield job's by exactly Yielded, each member stating the one value
     that selects it; and a motivation's parameters are closed, and a text
     job's;
   - a text job is of a file whose text is derived: DerivedTextMediaType is
     the types media-types/registry.json calls so;
   - a job:queued carries the description less the job's input, which a job
     that yields a resource alone has: its context;
   - a filter is closed and names fields the job description has, a mark
     filter always states its motivation, and a yield filter what is yielded;
   - JobResult has no discriminant, and its members are closed, state no
     kind and share no required member, so none is mistaken for another; the
     results the verbs report are, together, exactly its members;
   - the layout's record is a component;
   - the retry budgets (jobs/budgets.json) and the needs (jobs/needs.json)
     have one row for a mark job and one for each thing a yield job yields;
   - the dispatcher's rules (dispatcher/rules.json) are the ones JobRule names,
     each once, and each asks for a kind of job there is;
   - no need goes in a circle: the kind of job that makes what a job needs does
     not need, by any way, what that job makes;
   - every error dispatcher/look-cases.json ends a job with is one of the
     dispatcher's (dispatcher/messages.json), and each of those but the sweep's
     is ended with by a case. Its cases have every textSource of
     media-types/registry.json, and a last failure of every FailureClass and of
     none;
   - each refusal the dispatcher's messages (dispatcher/messages.json) state
     is of an operation the registry says the dispatcher answers;
   - Job's discriminator is its members, each one's status the value that
     selects it, and JobConclusion's is its members, each one's outcome;
   - a FailedJobConclusion is a JobFailCommand: JobFailCommand is open, and
     a failed conclusion requires what a job:fail requires, and states each
     member the two share as a job:fail states it, so a follower reads the
     sweep's conclusion as the job:fail it stands for;
   - DispatcherConfig and WorkerConfig default nothing, and leave optional
     only a field that is a secret's name ([...Env]): the dispatcher and a
     worker each read what their document says and supply nothing of their
     own. *)

let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let component name = Places.components ^ name ^ ".json"

(* The file a [$ref] written in [file] names. *)
let resolve ids file target =
  fst (Decode.resolve ids { target; file; pointer = "" })

let text = function Some (`String s) -> Some s | _ -> None

let texts = function
  | Some (`List items) ->
      List.filter_map (function `String s -> Some s | _ -> None) items
  | _ -> []

let keys = function Some (`Assoc members) -> List.map fst members | _ -> []
let same a b = List.sort compare a = List.sort compare b
let shown words = "[" ^ String.concat "," words ^ "]"
let anchored_text = "anchored-text"

let refusals ~ids ~(read_json : string -> Yojson.Safe.t option) =
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let schema file =
    match read_json file with
    | Some json -> json
    | None ->
        refuse file "" "is not there: the job protocol states it";
        `Null
  in
  let at pointer json = Decode.at_pointer pointer json in
  let job_types = texts (at "/enum" (schema (component "JobType"))) in
  let motivations = texts (at "/enum" (schema (component "Motivation"))) in
  let yielded = texts (at "/enum" (schema (component "Yielded"))) in
  let cancellation_file = component "JobCancelRequest" in
  let cancellation = schema cancellation_file in
  if
    not
      (same (keys (at "/properties" cancellation)) [ "_userId"; "jobId" ]
      && same (texts (at "/required" cancellation)) [ "jobId" ]
      && text (at "/properties/jobId/$ref" cancellation)
         = Some (Decode.base ^ "JobId.json"))
  then
    refuse cancellation_file ""
      "is not exactly one required jobId, a JobId, beside its emitter's \
       _userId: a cancellation names one job, and selects no other way";
  (* What [json], a schema of [file], states of its member [name]: itself, or
     in a part of its allOf. *)
  let rec stated_member file json name =
    match at ("/properties" / name) json with
    | Some member -> Some member
    | None ->
        List.find_map
          (fun part ->
            match text (at "/$ref" part) with
            | Some ref ->
                let file = resolve ids file ref in
                stated_member file (schema file) name
            | None -> stated_member file part name)
          (match at "/allOf" json with Some (`List parts) -> parts | _ -> [])
  in
  (* A union told apart by [property]: its mapping is its members, and the
     property of each member is exactly the value that selects it. Each member
     by its value, with its file. *)
  let told_apart name property =
    let file = component name in
    let union = schema file in
    let mapping =
      match at "/discriminator/mapping" union with
      | Some (`Assoc mapping) ->
          List.filter_map
            (function value, `String ref -> Some (value, ref) | _ -> None)
            mapping
      | _ -> []
    in
    if text (at "/discriminator/propertyName" union) <> Some property then
      refuse file "/discriminator" "%s is not told apart by %s" name property;
    let members =
      match at "/oneOf" union with
      | Some (`List members) ->
          List.filter_map (fun m -> text (at "/$ref" m)) members
      | _ -> []
    in
    if not (same members (List.map snd mapping)) then
      refuse file "/discriminator/mapping"
        "%s's discriminator maps %s, its members are %s" name
        (shown (List.map snd mapping))
        (shown members);
    List.map
      (fun (value, ref) ->
        let member_file = resolve ids file ref in
        let member = schema member_file in
        let selects =
          texts
            (Option.bind
               (stated_member member_file member property)
               (at "/enum"))
        in
        if selects <> [ value ] then
          refuse member_file
            ("" / "properties" / property)
            "%s selects %s by %s %s, whose %s is %s" name ref property value
            property (shown selects);
        (value, (member_file, member)))
      mapping
  in
  (* One whose values are exactly [domain] too. *)
  let partitions name property domain domain_name =
    let members = told_apart name property in
    let values = List.map fst members in
    if not (same values domain) then
      refuse (component name) "/discriminator/mapping"
        "%s is told apart by %s, %s is %s" name (shown values) domain_name
        (shown domain);
    members
  in
  let created = partitions "JobCreateCommand" "jobType" job_types "JobType" in
  let queued = partitions "JobQueuedEvent" "jobType" job_types "JobType" in
  let filters = partitions "JobFilter" "jobType" job_types "JobType" in
  let completed =
    partitions "JobCompleteCommand" "jobType" job_types "JobType"
  in
  let marks =
    partitions "MarkJobParams" "motivation" motivations "Motivation"
  in
  let yields = partitions "YieldJobParams" "yields" yielded "Yielded" in
  let asked = partitions "YieldJobRequest" "yields" yielded "Yielded" in
  List.iter
    (fun (motivation, (file, params)) ->
      if at "/additionalProperties" params <> Some (`Bool false) then
        refuse file ""
          "a %s job's parameters are open: a parameter it does not take would \
           be accepted"
          motivation)
    marks;
  Option.iter
    (fun (file, params) ->
      if at "/additionalProperties" params <> Some (`Bool false) then
        refuse file ""
          "a text job's parameters are open: a parameter it does not take \
           would be accepted")
    (List.assoc_opt anchored_text yields);
  let derived_file = component "DerivedTextMediaType" in
  let types = texts (at "/enum" (schema derived_file)) in
  let registry = "media-types/registry.json" in
  let derived =
    List.filter_map
      (fun row ->
        if text (at "/textSource" row) = Some "derived" then
          text (at "/mediaType" row)
        else None)
      (match Option.bind (read_json registry) (at "/mediaTypes") with
      | Some (`List rows) -> rows
      | _ -> [])
  in
  if not (same types derived) then
    refuse derived_file "/enum"
      "the types are %s, and the types whose text %s calls derived are %s"
      (shown types) registry (shown derived);
  let params_ref of_ job_type =
    Option.bind (List.assoc_opt job_type of_) (fun (_, json) ->
        text (at "/properties/params/$ref" json))
  in
  let show = Option.value ~default:"nothing" in
  (* A job:queued carries the description less the job's input: the
     parameters whole of a mark job and of a text job, and those of a job that
     yields a resource without the one member that is its input. *)
  if params_ref queued "mark" <> params_ref created "mark" then
    refuse
      (component "MarkJobQueuedEvent")
      "/properties/params"
      "job:queued carries %s of a mark job, and it is created with %s"
      (show (params_ref queued "mark"))
      (show (params_ref created "mark"));
  List.iter
    (fun (of_, member, union) ->
      if params_ref of_ "yield" <> Some (Decode.base ^ union ^ ".json") then
        refuse (component member) "/properties/params"
          "a yield job's parameters are %s here, and %s says what they are"
          (show (params_ref of_ "yield"))
          union)
    [
      (created, "YieldJobCreateCommand", "YieldJobParams");
      (queued, "YieldJobQueuedEvent", "YieldJobRequest");
    ];
  let queued_as yields = Option.map fst (List.assoc_opt yields asked) in
  (match (List.assoc_opt anchored_text yields, queued_as anchored_text) with
  | Some (created_file, _), Some queued_file when created_file <> queued_file ->
      refuse
        (component "YieldJobRequest")
        "/oneOf"
        "job:queued carries %s of a text job, and it is created with %s"
        queued_file created_file
  | _ -> ());
  (match List.assoc_opt "resource" yields with
  | Some (yield_file, yield_params) -> (
      match at "/allOf" yield_params with
      | Some (`List [ asked; input ])
        when Option.is_some (text (at "/$ref" asked)) ->
          let asked_ref = Option.get (text (at "/$ref" asked)) in
          if queued_as "resource" <> Some (resolve ids yield_file asked_ref)
          then
            refuse
              (component "YieldJobRequest")
              "/oneOf"
              "job:queued carries %s of a job that yields a resource, and what \
               it is asked for is %s"
              (show (queued_as "resource"))
              asked_ref;
          if
            not
              (same (keys (at "/properties" input)) [ "context" ]
              && same (texts (at "/required" input)) [ "context" ])
          then
            refuse yield_file "/allOf/1"
              "a yield job's input is %s, and job:queued leaves out exactly \
               its context"
              (shown (keys (at "/properties" input)));
          let asked_file = resolve ids yield_file asked_ref in
          if List.mem "context" (keys (at "/properties" (schema asked_file)))
          then
            refuse asked_file "/properties/context"
              "%s carries the context it is defined without" asked_ref
      | _ ->
          refuse yield_file "/allOf"
            "a yield job's parameters are not stated as what is asked for and \
             its input")
  | None -> ());
  (* A filter names fields of the job description, at the description's
     paths. *)
  List.iter
    (fun (job_type, (file, filter)) ->
      if at "/additionalProperties" filter <> Some (`Bool false) then
        refuse file "" "a %s filter is open" job_type;
      let described =
        Option.fold ~none:[]
          ~some:(fun (_, json) -> keys (at "/properties" json))
          (List.assoc_opt job_type created)
      in
      List.iter
        (fun name ->
          if not (List.mem name described) then
            refuse file
              ("" / "properties" / name)
              "a %s filter names %s, which a %s job description does not have"
              job_type name job_type)
        (keys (at "/properties" filter)))
    filters;
  (match List.assoc_opt "mark" filters with
  | Some (file, filter) ->
      List.iter
        (fun name ->
          List.iter
            (fun (motivation, (_, params)) ->
              if not (List.mem name (keys (at "/properties" params))) then
                refuse file
                  ("/properties/params/properties" / name)
                  "a mark filter names params.%s, which a %s job does not have"
                  name motivation)
            marks)
        (keys (at "/properties/params/properties" filter));
      if
        not
          (same
             (texts (at "/properties/params/required" filter))
             [ "motivation" ])
      then
        refuse file "/properties/params"
          "a mark filter does not always state its motivation"
  | None -> ());
  (match List.assoc_opt "yield" filters with
  | Some (file, filter) ->
      List.iter
        (fun name ->
          if
            not
              (List.exists
                 (fun (_, (file, params)) ->
                   Option.is_some (stated_member file params name))
                 asked)
          then
            refuse file
              ("/properties/params/properties" / name)
              "a yield filter names params.%s, which a yield job does not have"
              name)
        (keys (at "/properties/params/properties" filter));
      if
        not
          (same (texts (at "/properties/params/required" filter)) [ "yields" ])
      then
        refuse file "/properties/params"
          "a yield filter does not always state what is yielded"
  | None -> ());
  (* A result has no discriminant, so its members are told apart by what each
     alone carries: closed, with no required member in common. *)
  let results_file = component "JobResult" in
  let results = schema results_file in
  if Option.is_some (at "/discriminator" results) then
    refuse results_file "/discriminator"
      "JobResult has a discriminant of its own";
  let result_refs =
    match at "/oneOf" results with
    | Some (`List members) ->
        List.filter_map (fun m -> text (at "/$ref" m)) members
    | _ -> []
  in
  let required = Hashtbl.create 8 in
  List.iter
    (fun ref ->
      let file = resolve ids results_file ref in
      let result = schema file in
      if at "/additionalProperties" result <> Some (`Bool false) then
        refuse file "" "%s is open: another result would decode as it" ref;
      if List.mem "kind" (keys (at "/properties" result)) then
        refuse file "/properties/kind" "%s states a kind" ref;
      List.iter
        (fun name ->
          match Hashtbl.find_opt required name with
          | Some other ->
              refuse file "/required" "%s and %s both require %s" ref other name
          | None -> Hashtbl.replace required name ref)
        (texts (at "/required" result)))
    result_refs;
  (* A completion carries its verb's result. What is stored is any verb's
     (JobResult), so the verbs' results are, together, exactly its members. *)
  let reported =
    List.concat_map
      (fun (job_type, (file, completion)) ->
        match text (at "/properties/result/$ref" completion) with
        | None ->
            refuse file "/properties/result"
              "a %s completion's result is not a union of results" job_type;
            []
        | Some ref -> (
            let union_file = resolve ids file ref in
            let union = schema union_file in
            if Option.is_some (at "/discriminator" union) then
              refuse union_file "/discriminator"
                "%s has a discriminant of its own" ref;
            match at "/oneOf" union with
            | Some (`List members) ->
                List.filter_map (fun m -> text (at "/$ref" m)) members
            | _ ->
                refuse file "/properties/result"
                  "a %s completion's result is not a union of results" job_type;
                []))
      completed
  in
  if not (same (List.sort_uniq compare reported) result_refs) then
    refuse results_file "/oneOf" "the verbs report %s, JobResult is %s"
      (shown (List.sort_uniq compare reported))
      (shown result_refs);
  (match Option.bind (read_json "jobs/storage.json") (at "/bucket/record") with
  | Some (`String record) when Option.is_none (read_json (component record)) ->
      refuse "jobs/storage.json" "/bucket/record"
        "the storage layout's record %s is not a schema" record
  | _ -> ());
  let rows file pointer =
    match Option.bind (read_json file) (at pointer) with
    | Some (`List rows) -> rows
    | _ -> []
  in
  (* The kind of job [node] states: its type, and what it yields. *)
  let kind_of node =
    Option.map
      (fun job_type ->
        match text (at "/yields" node) with
        | Some yields -> job_type ^ "/" ^ yields
        | None -> job_type)
      (text (at "/jobType" node))
  in
  let kinds =
    List.concat_map
      (function
        | "yield" -> List.map (fun what -> "yield/" ^ what) yielded
        | job_type -> [ job_type ])
      job_types
  in
  List.iter
    (fun (file, pointer, what) ->
      let stated = List.filter_map kind_of (rows file pointer) in
      if not (same stated kinds) then
        refuse file pointer "the %s are of %s, and a job is one of %s" what
          (shown (List.sort compare stated))
          (shown (List.sort compare kinds)))
    [
      ("jobs/budgets.json", "/budgets", "budgets");
      ("jobs/needs.json", "/needs", "needs");
    ];
  let rules_file = "dispatcher/rules.json" in
  let rules = rows rules_file "/rules" in
  let rule_names = texts (at "/enum" (schema (component "JobRule"))) in
  let ruled = List.filter_map (fun rule -> text (at "/name" rule)) rules in
  if not (same ruled rule_names) then
    refuse rules_file "/rules" "the rules are %s, and JobRule names %s"
      (shown ruled) (shown rule_names);
  let maker rule = Option.bind (at "/job" rule) kind_of in
  List.iteri
    (fun i rule ->
      match maker rule with
      | Some kind when not (List.mem kind kinds) ->
          refuse rules_file
            (Printf.sprintf "/rules/%d/job" i)
            "asks for %s, and a job is one of %s" kind
            (shown (List.sort compare kinds))
      | _ -> ())
    rules;
  let needs = rows "jobs/needs.json" "/needs" in
  (* The kinds of job that make what [kind] needs. *)
  let makers_for kind =
    List.concat_map
      (fun row ->
        if kind_of row <> Some kind then []
        else
          List.concat_map
            (fun need ->
              List.filter_map
                (fun rule ->
                  if text (at "/exists" rule) = Some need then maker rule
                  else None)
                rules)
            (texts (at "/of" row)))
      needs
  in
  let rec leads_to kind seen from =
    List.exists
      (fun next ->
        next = kind
        || ((not (List.mem next seen)) && leads_to kind (next :: seen) next))
      (makers_for from)
  in
  List.iteri
    (fun i row ->
      match kind_of row with
      | Some kind when leads_to kind [ kind ] kind ->
          refuse "jobs/needs.json"
            (Printf.sprintf "/needs/%d/of" i)
            "a %s job needs what takes another %s job to make" kind kind
      | _ -> ())
    needs;
  let sweeps = "presumed-dead" in
  let errors =
    List.filter_map
      (fun row -> text (at "/name" row))
      (rows "dispatcher/messages.json" "/errors")
  in
  let looks = "dispatcher/look-cases.json" in
  let ended =
    List.mapi
      (fun i case -> (i, text (at "/mark/ended" case)))
      (rows looks "/cases")
  in
  List.iter
    (function
      | i, Some name when name = sweeps || not (List.mem name errors) ->
          refuse looks
            (Printf.sprintf "/cases/%d/mark/ended" i)
            "%s is no error the dispatcher ends a pending job with" name
      | _ -> ())
    ended;
  List.iter
    (fun name ->
      if name <> sweeps && not (List.mem (Some name) (List.map snd ended)) then
        refuse looks "/cases" "no case ends a job with %s" name)
    errors;
  let cases = rows looks "/cases" in
  let sources =
    List.filter_map (fun case -> text (at "/resource/textSource" case)) cases
  in
  let source_words =
    texts (Option.bind (read_json registry) (at "/textSource"))
  in
  if not (same (List.sort_uniq compare sources) source_words) then
    refuse looks "/cases"
      "the cases are of a textSource of %s, and the registry's are %s"
      (shown (List.sort_uniq compare sources))
      (shown (List.sort compare source_words));
  let classes =
    List.sort_uniq compare
      (List.concat_map
         (fun case ->
           List.filter_map
             (fun event ->
               if
                 text (at "/event" event) = Some "job:failed"
                 && at "/willRetry" event = Some (`Bool false)
               then
                 Some
                   (Option.value ~default:"none"
                      (text (at "/failureClass" event)))
               else None)
             (match at "/log" case with Some (`List log) -> log | _ -> []))
         cases)
  in
  let class_words =
    "none" :: texts (at "/enum" (schema (component "FailureClass")))
  in
  if not (same classes class_words) then
    refuse looks "/cases"
      "the cases have a last failure of the class %s, and one is of %s"
      (shown classes)
      (shown (List.sort compare class_words));
  let answered_by_dispatcher =
    match Option.bind (read_json "bus/registry.json") (at "/operations") with
    | Some (`List operations) ->
        List.filter_map
          (fun op ->
            match text (at "/answeredBy" op) with
            | Some "dispatcher" -> text (at "/request" op)
            | _ -> None)
          operations
    | _ -> []
  in
  (match
     Option.bind (read_json "dispatcher/messages.json") (at "/refusals")
   with
  | Some (`List rows) ->
      List.iteri
        (fun i row ->
          match text (at "/operation" row) with
          | Some op when not (List.mem op answered_by_dispatcher) ->
              refuse "dispatcher/messages.json"
                ("/refusals" / string_of_int i / "operation")
                "%s is no operation the registry says the dispatcher answers" op
          | _ -> ())
        rows
  | _ -> ());
  let fail_file = component "JobFailCommand" in
  let fail = schema fail_file in
  if at "/additionalProperties" fail = Some (`Bool false) then
    refuse fail_file "/additionalProperties"
      "is closed: a failed conclusion, which carries more, is read as a \
       job:fail";
  let concluded_file = component "FailedJobConclusion" in
  let concluded = schema concluded_file in
  let concluded_requires = texts (at "/required" concluded) in
  List.iter
    (fun name ->
      if not (List.mem name concluded_requires) then
        refuse concluded_file "/required"
          "does not require %s, which a job:fail requires: a failed conclusion \
           is read as a job:fail"
          name)
    (texts (at "/required" fail));
  (* A member as its schema holds it: all it states but its description. *)
  let stated = function
    | `Assoc members -> `Assoc (List.remove_assoc "description" members)
    | node -> node
  in
  List.iter
    (fun name ->
      match
        (at ("/properties" / name) fail, at ("/properties" / name) concluded)
      with
      | Some as_failed, Some as_concluded
        when stated as_failed <> stated as_concluded ->
          refuse concluded_file ("/properties" / name)
            "states %s otherwise than a job:fail does: a failed conclusion is \
             read as a job:fail"
            name
      | _ -> ())
    (keys (at "/properties" concluded));
  List.iter
    (fun (union, property) ->
      ignore
        (told_apart union property : (string * (string * Yojson.Safe.t)) list))
    [ ("Job", "status"); ("JobConclusion", "outcome") ];
  (* A document's schema, followed through what it refers to, into what it
     lists and into each of a union's members: a part stated in a file of its own
     is held as the rest is. A member that a oneOf says is there in this case and
     not in that is not optional. *)
  let settled_by_a_tie node name =
    match at "/oneOf" node with
    | Some (`List (_ :: _ as members)) ->
        List.for_all
          (fun member ->
            List.mem name (texts (at "/required" member))
            || List.mem name (texts (at "/not/required" member)))
          members
    | _ -> false
  in
  let rec everything_stated document file pointer path node =
    match text (at "/$ref" node) with
    | Some ref ->
        let target = resolve ids file ref in
        everything_stated document target "" path (schema target)
    | None -> (
        if Option.is_some (at "/default" node) then
          refuse file (pointer / "default") "%s defaults %s" document path;
        (match at "/oneOf" node with
        | Some (`List members) ->
            List.iteri
              (fun i member ->
                everything_stated document file
                  (pointer / "oneOf" / string_of_int i)
                  path member)
              members
        | _ -> ());
        match (text (at "/type" node), node) with
        | Some "array", _ ->
            Option.iter
              (everything_stated document file (pointer / "items") (path ^ "[]"))
              (at "/items" node)
        | Some "object", _ ->
            let required = texts (at "/required" node) in
            List.iter
              (fun name ->
                let property_at =
                  if path = "" then name else path ^ "." ^ name
                in
                if
                  (not (List.mem name required))
                  && (not (settled_by_a_tie node name))
                  && not (String.ends_with ~suffix:"Env" name)
                then
                  refuse file
                    (pointer / "properties" / name)
                    "%s leaves %s optional" document property_at;
                Option.iter
                  (everything_stated document file
                     (pointer / "properties" / name)
                     property_at)
                  (at ("" / "properties" / name) node))
              (keys (at "/properties" node))
        | _ -> ())
  in
  List.iter
    (fun (document, area) ->
      let file = area ^ "/" ^ document ^ ".json" in
      match read_json file with
      | None ->
          refuse file "" "%s is not a schema of specs/src/%s" document area
      | Some json -> everything_stated document file "" "" json)
    [ ("DispatcherConfig", "dispatcher"); ("WorkerConfig", "worker") ];
  List.rev !found
