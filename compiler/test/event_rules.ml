(* event_rules.exe ROOT: the rules of archivist/event-rules.json, carried out on
   the example knowledge base (archivist/example-cases.json) and on each stream
   of archivist/event-rule-cases.json, come to every view, projection,
   storage-uri entry and conversation those say; the rules, wrong in one place,
   do not, but where [unnoticed] says why; and contract/ARCHIVIST.md, under
   Protocol's ROOT, shows the rules as they are printed, and lean/ gives them
   to Lean so. *)

module T = Tables.Archivist_event_rules
module R = Tables.Bus_registry
module Example = Tables.Archivist_example_cases
module Cases = Tables.Archivist_event_rule_cases
module Rules = Xynolog_protocol.Event_rules

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let tables = spec.tables

let valid schema value =
  Validate.errors spec.ids ~codes:spec.codes (Spec.schema_at spec) schema value
    ""
  = []

let rules = tables.archivist_event_rules

let member path json =
  match Rules.member path json with
  | Some value -> value
  | None -> failwith (path ^ " is absent of " ^ Yojson.Safe.to_string json)

let text path json =
  match member path json with
  | `String text -> text
  | _ -> failwith (path ^ " is no text")

let list path json =
  match member path json with
  | `List items -> items
  | _ -> failwith (path ^ " is no list")

(* Every recorded event of [example]'s files, a stream's in their order. *)
let events (example : Example.cases_item) =
  List.concat_map
    (fun (file : Example.files_item) ->
      if String.ends_with ~suffix:".jsonl" file.path then
        List.map Yojson.Safe.from_string
          (List.filter (( <> ) "") (String.split_on_char '\n' file.text))
      else [])
    example.files

(* What [log], the events of every stream, adds up to by [rules]: each kind of
   stream's state, by the id of what the stream is of, and none where an event of
   it does not fit. *)
let states (rules : T.t) log =
  let kind_of event =
    Option.map
      (fun (kind, _) -> R.kind_value kind)
      (Event_case_rules.stream_of tables.bus_registry event)
  in
  let of_ stream id_of =
    let f = Rules.of_stream rules stream in
    let own =
      List.filter
        (fun e -> kind_of e = Some (T.bus_registry_kind_value stream))
        log
    in
    List.map
      (fun id ->
        (id, Rules.state f ~id (List.filter (fun e -> id_of e = id) own)))
      (List.sort_uniq compare (List.map id_of own))
  in
  ( of_ Resource (text "resourceId"),
    of_ Vocabulary (fun _ -> ""),
    of_ Principal (fun _ -> ""),
    of_ Conversation (text "payload.conversationId") )

(* [states], each of which there is. *)
let there states =
  List.map
    (function
      | id, Some state -> (id, state)
      | id, None -> failwith (Printf.sprintf "%S comes to nothing" id))
    states

(* [json] with the members of each object in one order. *)
let rec sorted : Yojson.Safe.t -> Yojson.Safe.t = function
  | `Assoc members ->
      `Assoc
        (List.sort compare
           (List.map (fun (name, value) -> (name, sorted value)) members))
  | `List items -> `List (List.map sorted items)
  | json -> json

let without name = function
  | `Assoc members -> `Assoc (List.remove_assoc name members)
  | json -> json

let within path f json = Rules.with_at (Rules.segments path) (Option.map f) json

(* Where a representation is in the list says nothing. *)
let view_of state =
  within "resource.representations"
    (function
      | `List items -> `List (List.sort compare (List.map sorted items))
      | it -> it)
    (without "texts" state)

(* [json] with each agent called what [profiles] has it called. *)
let rec named profiles : Yojson.Safe.t -> Yojson.Safe.t = function
  | `Assoc members as json when List.mem_assoc "@type" members -> (
      match
        Option.bind
          (Rules.at [ "profiles"; text "@id" json ] profiles)
          (Rules.member "name")
      with
      | Some name -> `Assoc (members @ [ ("name", name) ])
      | None -> json)
  | `Assoc members ->
      `Assoc (List.map (fun (n, value) -> (n, named profiles value)) members)
  | `List items -> `List (List.map (named profiles) items)
  | json -> json

(* What is said that the rules do not come to, each by its name. *)
type found = string list ref

let holds (found : found) what expected got =
  if sorted expected <> sorted got then
    found :=
      Printf.sprintf "%s is\n  %s\nand the rules come to\n  %s" what
        (Yojson.Safe.to_string (sorted expected))
        (Yojson.Safe.to_string (sorted got))
      :: !found

(* The part [name] of [vocabulary], which is a projection. *)
let part name vocabulary = `Assoc [ (name, member name vocabulary) ]

(* That the conversation [id], of [state], is answered as [conversation], and
   each of its runs as one of [runs]: called what its first message is, one of
   [resources], where it has no name, and with each agent called what [profiles]
   say. *)
let holds_conversation found ~resources ~profiles id state conversation runs =
  let state = named profiles state in
  let title =
    match Rules.member "name" state with
    | Some name -> name
    | None ->
        let first = List.hd (list "turns" state) in
        member "resource.name"
          (List.assoc (text "message.resourceId" first) resources)
  in
  holds found ("the conversation " ^ id) conversation
    (Rules.with_at [ "title" ]
       (fun _ -> Some title)
       (within "runs"
          (function
            | `List runs -> `List (List.map (without "steps") runs) | it -> it)
          state));
  List.iter
    (fun detail ->
      let run_id = member "run.runId" detail in
      let run =
        List.find (fun run -> member "runId" run = run_id) (list "runs" state)
      in
      holds found
        ("the run " ^ Yojson.Safe.to_string run_id)
        detail
        (`Assoc
           [
             ("conversationId", `String id);
             ("run", without "steps" run);
             ("steps", member "steps" run);
           ]))
    runs

(* What [example] says that [rules] do not come to. *)
let differences (rules : T.t) (example : Example.cases_item) =
  let resources, vocabulary, principals, conversations =
    states rules (events example)
  in
  let resources = there resources and conversations = there conversations in
  let found = ref [] in
  let holds = holds found in
  let derived =
    List.map
      (fun (f : Example.derived_item) ->
        match
          Layout_rules.derived_kinds_of ~valid tables.archivist_derived f.path
        with
        | [ (kind, _, _) ] -> (kind, f)
        | _ -> failwith (f.path ^ " is of no one kind"))
      example.derived
  in
  let of_kind kind =
    List.filter_map
      (fun (k, (f : Example.derived_item)) ->
        if k = kind then Some f.value else None)
      derived
  in
  let one states =
    match there states with
    | [ (_, state) ] -> state
    | states ->
        failwith (Printf.sprintf "there are %d states" (List.length states))
  in
  let vocabulary = one vocabulary and profiles = one principals in
  (* Whom [profiles] are of, in the order they are in. *)
  let whose profiles =
    match member "profiles" profiles with
    | `Assoc members -> `List (List.map (fun (did, _) -> `String did) members)
    | _ -> failwith "the profiles are by no key"
  in
  List.iter
    (fun (kind, state) ->
      List.iter (fun value -> holds kind value state) (of_kind kind))
    [
      ("entityTypes", part "entityTypes" vocabulary);
      ("tagSchemas", part "tagSchemas" vocabulary);
      ("profiles", profiles);
    ];
  List.iter
    (fun value ->
      holds "the order of the profiles" (whose value) (whose profiles))
    (of_kind "profiles");
  let views = of_kind "view" in
  holds "whose the views are"
    (`List (List.sort compare (List.map (member "resource.@id") views)))
    (`List (List.map (fun (id, _) -> `String id) resources));
  List.iter
    (fun view ->
      let id = text "resource.@id" view in
      holds ("the view of " ^ id) (view_of view)
        (view_of (List.assoc id resources)))
    views;
  (* Each place a resource has a file at, its display's, another's, or that of
     the text of a content it had before. *)
  let entries =
    List.concat_map
      (fun (id, state) ->
        List.filter_map
          (fun file ->
            Option.bind (Rules.member "storageUri" file) (function
              | `String uri ->
                  Option.map
                    (fun place ->
                      `Assoc
                        [ ("uri", `String place); ("resourceId", `String id) ])
                    (Rules.place uri)
              | _ -> None))
          (list "resource.representations" state @ list "texts" state))
      resources
  in
  holds "the storage-uri entries"
    (`List (List.sort compare (List.map sorted (of_kind "storageUri"))))
    (`List (List.sort_uniq compare (List.map sorted entries)));
  List.iter
    (fun (given : Example.conversations_item) ->
      let id = text "conversationId" given.conversation in
      holds_conversation found ~resources ~profiles id
        (List.assoc id conversations)
        given.conversation given.runs)
    example.conversations;
  List.rev !found

(* What [cases] say that [rules] do not come to. *)
let cases_differ (rules : T.t) (cases : Cases.cases_item list) =
  let found = ref [] in
  let says (case : Cases.cases_item) what =
    found := Printf.sprintf "%S: %s" case.why what :: !found
  in
  let come_to =
    List.map
      (fun (case : Cases.cases_item) -> (case, states rules case.events))
      cases
  in
  let resources =
    List.concat_map (fun (_, (resources, _, _, _)) -> there resources) come_to
  in
  List.iter
    (fun ((case : Cases.cases_item), come_to) ->
      match (case.comes_to, come_to) with
      | View { view }, ([ (_, Some state) ], _, _, _) ->
          holds found case.why (view_of view) (view_of state)
      | Vocabulary { entity_types; tag_schemas }, (_, [ (_, Some state) ], _, _)
        ->
          holds found case.why entity_types (part "entityTypes" state);
          holds found case.why tag_schemas (part "tagSchemas" state)
      | Conversation { conversation; runs }, (_, _, _, [ (id, Some state) ]) ->
          holds_conversation found ~resources ~profiles:(`Assoc []) id state
            conversation runs
      | Misfit, (_, _, _, [ (_, None) ]) -> (
          let all_but_last =
            List.filteri
              (fun i _ -> i < List.length case.events - 1)
              case.events
          in
          match states rules all_but_last with
          | _, _, _, [ (_, Some _) ] -> ()
          | _ -> says case "an event before the last does not fit")
      | Misfit, _ -> says case "the rules come to a state"
      | (View _ | Vocabulary _ | Conversation _), _ ->
          says case "the rules come to nothing")
    come_to;
  List.rev !found

let each f items = List.concat (List.mapi f items)
let but i items = List.filteri (fun j _ -> j <> i) items
let nth i item items = List.mapi (fun j it -> if j = i then item else it) items

(* A thing that holds terms with the word a term is said in left out, for each
   word there is. *)
let unworded say (term : T.rule_term) again =
  match term.as_ with
  | None -> []
  | Some word ->
      [
        ( Printf.sprintf "%s without %s" say (T.rule_term_as_value word),
          again { term with as_ = None } );
      ]

(* [members] with one left out, and with one's word left out. *)
let of_members say (members : T.rule_member list) again =
  each
    (fun i (m : T.rule_member) ->
      let say = Printf.sprintf "%s %s" say m.member in
      (say, again (but i members))
      :: unworded say m.value (fun value ->
          again (nth i { m with value } members)))
    members

(* [step] with a line left out, with another way of adding to a list, and with
   everything in a list changed where one thing is. *)
let of_step say (step : T.rule_step) again =
  let of_lines =
    each
      (fun i (c : T.rule_change) ->
        let say =
          Printf.sprintf "%s: %s %s" say
            (T.rule_change_how_value c.how)
            c.member
        in
        let changed c = again { step with set = nth i c step.set } in
        (say, again { step with set = but i step.set })
        ::
        (match c.how with
        | Keep_first ->
            [
              (say ^ " as keep-last", changed { c with how = Keep_last });
              (say ^ " as append", changed { c with how = Append });
            ]
        | Keep_last ->
            [
              (say ^ " as keep-first", changed { c with how = Keep_first });
              (say ^ " as append", changed { c with how = Append });
            ]
        | _ -> [])
        @ Option.fold ~none:[]
            ~some:(fun value ->
              unworded say value (fun value ->
                  changed { c with value = Some value }))
            c.value)
      step.set
  in
  let within = Option.value ~default:[] step.within in
  of_lines
  @ each
      (fun i (w : T.rule_within) ->
        let changed w = again { step with within = Some (nth i w within) } in
        let say = Printf.sprintf "%s: in %s" say w.list in
        (if w.key = None && w.where = None then []
         else
           [
             (say ^ ", each thing", changed { w with key = None; where = None });
           ])
        @
        match w.where with
        | Some ({ as_place = Some (); _ } as where) ->
            [
              ( say ^ ", not as a place",
                changed { w with where = Some { where with as_place = None } }
              );
            ]
        | _ -> [])
      within

let of_steps say steps again =
  each
    (fun i step -> of_step say step (fun step -> again (nth i step steps)))
    steps

(* The rules, wrong in one place, for each place there is, by what is wrong. *)
let wrong =
  each
    (fun i (f : T.functions_item) ->
      let again f = { rules with functions = nth i f rules.functions } in
      of_members (f.name ^ ": begins") f.begins (fun begins ->
          again { f with begins })
      @ of_steps f.name f.every (fun every -> again { f with every })
      @ (if f.shows_text = None then []
         else [ (f.name ^ ": showText", again { f with shows_text = None }) ])
      @ each
          (fun j (l : T.lists_item) ->
            if l.in_dictionary_order = None then []
            else
              [
                ( Printf.sprintf "%s: the order of %s" f.name l.list,
                  again
                    {
                      f with
                      lists =
                        nth j { l with in_dictionary_order = None } f.lists;
                    } );
              ])
          f.lists
      @ each
          (fun j (r : T.rules_item) ->
            let again r = again { f with rules = nth j r f.rules } in
            let say = List.hd r.events in
            let needs = Option.value ~default:[] r.needs in
            each
              (fun k (n : T.rule_need) ->
                [
                  ( Printf.sprintf "%s: needs %s %s" say
                      (T.rule_need_how_value n.how)
                      n.member,
                    again { r with needs = Some (but k needs) } );
                ])
              needs
            @ of_steps say r.steps (fun steps -> again { r with steps })
            @ Option.fold ~none:[]
                ~some:(fun steps ->
                  of_steps (say ^ " otherwise") steps (fun steps ->
                      again { r with otherwise = Some steps }))
                r.otherwise
            @ Option.fold ~none:[]
                ~some:(fun (added : T.added) ->
                  of_members (say ^ ": added") added.with_ (fun with_ ->
                      again { r with added = Some { added with with_ } }))
                r.added)
          f.rules)
    rules.functions

(* What of [wrong] comes to the same whatever the log, each with why. *)
let unnoticed =
  let own_key = "a text is its own key, so it takes its own place"
  and no_empty_body = "no annotation has an empty list as its body" in
  [
    ( "changeResource: begins annotations.updatedAt",
      "every event says when it was, and a resource has one" );
    ("mark:added: added body", no_empty_body);
    ("mark:added: added body without or-none", no_empty_body);
    ( "mark:entity-tag-added: keep-first resource.entityTypes as keep-last",
      own_key );
    ( "changeVocabulary: begins entityTypes",
      "an Archivist adds the entity types it begins with before any other" );
    ("frame:entity-type-added: keep-first entityTypes as keep-last", own_key);
    ("changeConversation: begins turns", "a conversation with no turn is none");
  ]

let fail fmt =
  Printf.ksprintf
    (fun why ->
      prerr_endline why;
      exit 1)
    fmt

(* The page, changed, must be refused with this among what it is refused for. *)
let page_refused root ~why change expected =
  let page =
    In_channel.with_open_bin
      (Filename.concat root Rules.protocol)
      In_channel.input_all
  in
  let copied = Filename.temp_dir "event-rules" "" in
  Sys.mkdir (Filename.concat copied "contract") 0o755;
  Out_channel.with_open_bin (Filename.concat copied Rules.protocol) (fun out ->
      Out_channel.output_string out (change page));
  let found =
    List.map
      (fun (e : Decode.error) -> e.message)
      (Rules.contract ~root:copied rules)
  in
  if not (List.exists (String.starts_with ~prefix:expected) found) then
    fail "An ARCHIVIST.md that %s was not refused with:\n  %s\nbut with:\n  %s"
      why expected
      (String.concat "\n  " found)

let replaced term by page =
  let term = Re.compile (Re.str term) in
  if not (Re.execp term page) then
    failwith "ARCHIVIST.md has nothing to change here";
  Re.replace_string ~all:false term ~by page

let of_the_page root =
  let another =
    "shows a rule in Lean's notation that is not printed from \
     archivist/event-rules.json, or shows one twice"
  in
  page_refused root ~why:"says another thing of an event"
    (replaced "resource.archived := true }" "resource.archived := false }")
    "does not show changeResource as printed:";
  page_refused root ~why:"says another thing of an operation"
    (replaced "`l` with `a` at its end. |" "`l` with `a` first. |")
    "does not show the operations as printed:";
  page_refused root ~why:"has a rule of its own"
    (fun page -> page ^ "\n```lean\ndef mine : Prop := True\n```\n")
    another;
  page_refused root ~why:"shows a rule twice"
    (fun page ->
      page ^ "\n" ^ List.assoc "changeProfiles" (Rules.printed rules) ^ "\n")
    another

(* A rule of each function changed, and Lean is given the function as it was. *)
let of_lean root =
  let messages rules =
    List.map Decode.error_to_string (Rules.lean ~root rules)
  in
  (match messages rules with
  | [] -> ()
  | found -> fail "%s" (String.concat "\n" found));
  List.iteri
    (fun i (f : T.functions_item) ->
      let changed = { f with log = f.log ^ "Changed" } in
      let expected =
        Printf.sprintf "%s: /: does not give Lean %s as printed:"
          (Rules.lean_module f) f.name
      in
      match
        messages { rules with functions = nth i changed rules.functions }
      with
      | [ found ] when String.starts_with ~prefix:expected found -> ()
      | found ->
          fail "%s, changed, was not refused with:\n  %s\nbut with:\n  %s"
            f.name expected
            (String.concat "\n  " found))
    rules.functions

(* Each of principals/kind-cases.json is the agent `agent` makes of it. *)
let of_agents () =
  List.iter
    (fun (case : Tables.Principals_kind_cases.cases_item) ->
      let type_ =
        match case.kind with Person -> "Person" | Software -> "Software"
      in
      let made = Rules.agent case.did in
      if made <> `Assoc [ ("@type", `String type_); ("@id", `String case.did) ]
      then
        fail "%s (%s) is made %s" case.did case.why (Yojson.Safe.to_string made))
    tables.principals_kind_cases.cases

let () =
  let differ rules =
    List.concat_map (differences rules) tables.archivist_example_cases.cases
    @ cases_differ rules tables.archivist_event_rule_cases.cases
  in
  (match differ rules with
  | [] -> ()
  | found -> fail "The rules do not come to it:\n%s" (String.concat "\n" found));
  let same_with rules =
    match differ rules with
    | [] -> true
    | _ :: _ -> false
    | exception (Failure _ | Not_found | Invalid_argument _) -> false
  in
  let found =
    List.filter_map
      (fun (what, rules) -> if same_with rules then Some what else None)
      wrong
  in
  if found <> List.map fst unnoticed then
    fail
      "Of %d ways the rules could be wrong, neither the example nor a case \
       notices:\n\
       %s"
      (List.length wrong)
      (String.concat "\n" (List.map (Printf.sprintf "%S;") found));
  of_agents ();
  (match Rules.contract ~root:Sys.argv.(1) rules with
  | [] -> ()
  | found ->
      fail "%s" (String.concat "\n" (List.map Decode.error_to_string found)));
  of_the_page Sys.argv.(1);
  of_lean Sys.argv.(1);
  Printf.printf
    "The rules come to what the example and the cases say; of %d ways they \
     could be wrong all but %d, which no log can show, are noticed; and \
     ARCHIVIST.md shows them, and lean/ has them, as they are printed\n"
    (List.length wrong) (List.length unnoticed)
