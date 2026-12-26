(* What bus/registry.json holds that its schema cannot state (see
   contract/EVENT-BUS.md for the rules).

   Its lists: each channel is declared once and named only where declared;
   each crossing channel declares its kind and audience, each request and
   command its effect, and each channel that crosses and is no reply who may
   emit it, from roles principals/roles.json declares, with no default for
   any; an operation's two replies have one emitter; each payload is one
   whose members can be told, and each channel somebody may emit that writes,
   or whose payload names its emitter, takes an instrument or is given the
   reason it takes none, and its payload has the field, a list of Instrument,
   or lacks it, as its channel says; each payload field the bus writes, the trace's and the
   stamps', is a name that begins with [_] and a letter; and each operation's
   failure carries a CommandError, or a
   component that composes one with allOf.

   Its prose, which every SDK's generator lays out for its own language, so the
   registry states it in no language's shape: a text is one line of words,
   with no line break, no tab, no space at either end or two together (no
   indent, no alignment), no comment or list marker and no [{@link}]; and a
   break neither leads a listing (the first channel of each of channelOrder's
   lists, the first operation) nor follows another. *)

module R = Tables.Bus_registry

let file = "bus/registry.json"
let indexed list = List.mapi (fun i x -> (i, x)) list

let name : R.channels_item -> string = function
  | Schema { channel; _ }
  | Envelope { channel; _ }
  | Stored_event { channel; _ }
  | Void { channel; _ }
  | Empty { channel; _ } ->
      channel

let lists ~roles (reg : R.t) =
  let problems = ref [] in
  let refuse pointer fmt =
    Printf.ksprintf
      (fun message ->
        problems := { Decode.file; pointer; message } :: !problems)
      fmt
  in
  let declared = Hashtbl.create 256 in
  List.iter
    (fun (i, (c : R.channels_item)) ->
      if Hashtbl.mem declared (name c) then
        refuse
          (Printf.sprintf "/channels/%d" i)
          "channel %S is declared more than once" (name c)
      else Hashtbl.replace declared (name c) c)
    (indexed reg.channels);
  let known pointer ch =
    if not (Hashtbl.mem declared ch) then
      refuse pointer "names %S, which is not declared in channels[]" ch
  in
  let known_list pointer list =
    List.iteri (fun i ch -> known (Printf.sprintf "%s/%d" pointer i) ch) list
  in
  known_list "/channelOrder/eventMap" reg.channel_order.event_map;
  known_list "/channelOrder/schemas" reg.channel_order.schemas;
  let requests =
    List.map (fun (o : R.operations_item) -> o.request) reg.operations
  in
  let replies =
    List.concat_map
      (fun (o : R.operations_item) -> [ o.result; o.failure ])
      reg.operations
  in
  let owners = Hashtbl.create 64 in
  List.iter
    (fun (i, (o : R.operations_item)) ->
      let at member = Printf.sprintf "/operations/%d/%s" i member in
      known (at "request") o.request;
      known (at "result") o.result;
      known (at "failure") o.failure;
      (match Hashtbl.find_opt declared o.request with
      | Some (R.Schema { validate = Some _; _ }) | None -> ()
      | Some _ ->
          refuse (at "request")
            "%S is an operation's request and names no validate schema: \
             /bus/emit could never accept it, so Bus.request could never send \
             it"
            o.request);
      if List.mem o.request replies then
        refuse (at "request") "%S is both a request and a reply" o.request;
      List.iter
        (fun (role, ch) ->
          match Hashtbl.find_opt owners ch with
          | Some owner ->
              refuse (at role)
                "%S is the %s of both %s and %s: a reply channel is one \
                 operation's"
                ch role owner o.request
          | None -> Hashtbl.replace owners ch o.request)
        [ ("result", o.result); ("failure", o.failure) ])
    (indexed reg.operations);
  let operation_channel ch = List.mem ch requests || List.mem ch replies in
  (* One owner per channel across an axis's values, which name only declared
     channels, each once. *)
  let axis name values =
    let owner = Hashtbl.create 64 in
    List.iter
      (fun (value, list) ->
        let pointer = Printf.sprintf "/%s/%s" name value in
        known_list pointer list;
        List.iteri
          (fun i ch ->
            let at = Printf.sprintf "%s/%d" pointer i in
            if
              List.exists (String.equal ch)
                (List.filteri (fun j _ -> j < i) list)
            then refuse at "%s.%s lists %S more than once" name value ch
            else
              match Hashtbl.find_opt owner ch with
              | Some prior ->
                  refuse at
                    "%S is declared both %s.%s and %s.%s: a channel crosses \
                     exactly one way"
                    ch name prior name value
              | None -> Hashtbl.replace owner ch value)
          list)
      values;
    owner
  in
  let kind_of =
    axis "kind" [ ("command", reg.kind.command); ("event", reg.kind.event) ]
  in
  let audience_of =
    axis "audience"
      [
        ("everyone", reg.audience.everyone);
        ("scoped", reg.audience.scoped);
        ("declared", reg.audience.declared);
      ]
  in
  known_list "/inProcess/channels" reg.in_process.channels;
  let in_process = reg.in_process.channels in
  List.iter
    (fun ch ->
      if operation_channel ch then (
        Option.iter
          (refuse "/kind"
             "%S belongs to an operation, so its kind is derived: remove it \
              from kind.%s"
             ch)
          (Hashtbl.find_opt kind_of ch);
        Option.iter
          (refuse "/audience"
             "%S belongs to an operation, so its audience is derived: remove \
              it from audience.%s"
             ch)
          (Hashtbl.find_opt audience_of ch));
      if List.mem ch in_process then (
        Option.iter
          (refuse "/inProcess/channels"
             "%S is declared inProcess and given audience.%s: inProcess means \
              it never crosses"
             ch)
          (Hashtbl.find_opt audience_of ch);
        Option.iter
          (refuse "/inProcess/channels"
             "%S is declared inProcess and given kind.%s: inProcess means it \
              never crosses"
             ch)
          (Hashtbl.find_opt kind_of ch)))
    (List.map name reg.channels);
  List.iter
    (fun (i, (c : R.channels_item)) ->
      let at = Printf.sprintf "/channels/%d" i in
      let channel = name c in
      if not (List.mem channel in_process || operation_channel channel) then (
        if not (Hashtbl.mem kind_of channel) then
          refuse at
            "channel %S declares no kind: add it to kind.command or \
             kind.event, or to inProcess if it never crosses. There is no \
             default."
            channel;
        if not (Hashtbl.mem audience_of channel) then
          refuse at
            "channel %S declares no audience: add it to audience.everyone, \
             audience.scoped or audience.declared. There is no default."
            channel);
      (match c with
      | Stored_event { event; _ } when event <> channel ->
          refuse at
            "%S is a stored event named %S: a persisted event is published on \
             the channel of its own type"
            channel event
      | Schema { schema; validate = Some validate; _ } when validate <> schema
        ->
          refuse at
            "%S carries %s and validates against %s: one channel, one schema"
            channel schema validate
      | Envelope { validate = Some validate; _ }
      | Stored_event { validate = Some validate; _ }
      | Void { validate = Some validate; _ }
      | Empty { validate = Some validate; _ } ->
          (* The schema's description says so, and Schema has no null
             literal to state it with. *)
          refuse at
            "%S validates against %s and carries no schema: only a channel \
             that carries one is validated against it"
            channel validate
      | _ -> ());
      match (Hashtbl.find_opt audience_of channel, c) with
      | Some "scoped", (Schema _ | Envelope _ | Void _ | Empty _) ->
          refuse at
            "%S has audience scoped and is no stored event: a resource's scope \
             carries the events of its record"
            channel
      | Some "scoped", Stored_event { stream = { kind; _ }; _ }
        when kind <> Resource ->
          refuse at
            "%S has audience scoped and is in no resource's stream: a \
             resource's scope carries the events of its record"
            channel
      | _ -> ())
    (indexed reg.channels);
  (* Whether emitting a request or a command changes the knowledge base is
     declared, since the gateway reads it to decide whether an emit was an
     act. *)
  let acts = requests @ reg.kind.command in
  let effect_of = Hashtbl.create 64 in
  List.iter
    (fun (side, list) ->
      let pointer = "/effect/" ^ side in
      known_list pointer list;
      List.iteri
        (fun i ch ->
          let at = Printf.sprintf "%s/%d" pointer i in
          if
            List.exists (String.equal ch) (List.filteri (fun j _ -> j < i) list)
          then refuse at "effect.%s lists %S more than once" side ch
          else (
            (match Hashtbl.find_opt effect_of ch with
            | Some prior ->
                refuse at
                  "%S is declared both effect.%s and effect.%s: an emit either \
                   changes the knowledge base or it does not"
                  ch prior side
            | None -> Hashtbl.replace effect_of ch side);
            if not (List.mem ch acts) then
              refuse at
                "effect.%s names %S, which is neither an operation's request \
                 nor a kind.command: only those ask the knowledge base to act"
                side ch))
        list)
    [ ("writes", reg.effect_.writes); ("reads", reg.effect_.reads) ];
  List.iter
    (fun ch ->
      if not (Hashtbl.mem effect_of ch) then
        refuse "/effect"
          "%S declares no effect: add it to effect.writes or effect.reads. \
           There is no default."
          ch)
    acts;
  (* Who may emit a channel through /bus/emit. A reply's and an inProcess
     channel's are derived (May_emit), so neither is listed, but for the
     replies of an operation a worker answers: a worker holds no service's
     role, so one role lists both. Every other channel is listed once. *)
  let may_emit = reg.may_emit in
  let declared_role pointer role =
    if not (List.mem role roles) then
      refuse pointer "principals/roles.json declares no role %S" role
  in
  declared_role "/mayEmit/replies" may_emit.replies;
  List.iteri
    (fun i (r : R.roles_item) ->
      let at = Printf.sprintf "/mayEmit/roles/%d/role" i in
      declared_role at r.role;
      if
        List.exists
          (fun (prior : R.roles_item) -> String.equal prior.role r.role)
          (List.filteri (fun j _ -> j < i) may_emit.roles)
      then refuse at "mayEmit.roles names %S more than once" r.role)
    may_emit.roles;
  let members =
    ("anyone", "/mayEmit/anyone", may_emit.anyone)
    :: List.mapi
         (fun i (r : R.roles_item) ->
           ( "roles." ^ r.role,
             Printf.sprintf "/mayEmit/roles/%d/channels" i,
             r.channels ))
         may_emit.roles
    @ [ ("nobody", "/mayEmit/nobody", may_emit.nobody) ]
  in
  let may_answer =
    List.filter_map
      (fun (r : R.roles_item) ->
        if String.equal r.role may_emit.replies then None
        else Some ("roles." ^ r.role))
      may_emit.roles
  in
  let emitter_of = Hashtbl.create 256 in
  List.iter
    (fun (member, pointer, list) ->
      known_list pointer list;
      List.iteri
        (fun i ch ->
          let at = Printf.sprintf "%s/%d" pointer i in
          if
            List.exists (String.equal ch) (List.filteri (fun j _ -> j < i) list)
          then refuse at "mayEmit.%s lists %S more than once" member ch
          else
            let derived =
              List.mem ch replies && not (List.mem member may_answer)
            in
            (match Hashtbl.find_opt emitter_of ch with
            | Some prior ->
                refuse at
                  "%S is declared both mayEmit.%s and mayEmit.%s: a channel \
                   has one emitter"
                  ch prior member
            | None when derived -> ()
            | None -> Hashtbl.replace emitter_of ch member);
            if derived then
              refuse at
                "%S is an operation's reply, so who may emit it is derived \
                 from mayEmit.replies: remove it from mayEmit.%s"
                ch member
            else if List.mem ch in_process then
              refuse at
                "%S is declared inProcess, so nobody emits it at the gateway: \
                 remove it from mayEmit.%s"
                ch member
            else if member = "nobody" && List.mem ch requests then
              refuse at
                "%S is an operation's request: an operation nobody may ask is \
                 never answered"
                ch
            else
              match (member, Hashtbl.find_opt declared ch) with
              | "nobody", Some (R.Schema { validate = Some validate; _ }) ->
                  refuse at
                    "%S validates against %s, and nobody may emit it: \
                     /bus/emit holds no payload of it to a schema"
                    ch validate
              | _ -> ())
        list)
    members;
  List.iter
    (fun (i, (o : R.operations_item)) ->
      let at = Printf.sprintf "/operations/%d" i in
      match
        ( o.answered_by,
          Hashtbl.find_opt emitter_of o.result,
          Hashtbl.find_opt emitter_of o.failure )
      with
      | Worker, Some result, Some failure when String.equal result failure -> ()
      | Worker, _, _ ->
          refuse at
            "a worker answers %S, and holds no service's role: one role in \
             mayEmit.roles lists both %S and %S"
            o.request o.result o.failure
      | _, None, None -> ()
      | _, Some member, _ | _, None, Some member ->
          refuse at
            "a service answers %S, so who may send %S and %S is derived from \
             mayEmit.replies: remove them from mayEmit.%s"
            o.request o.result o.failure member)
    (indexed reg.operations);
  List.iter
    (fun (i, c) ->
      let channel = name c in
      if
        not
          (List.mem channel in_process
          || List.mem channel replies
          || Hashtbl.mem emitter_of channel)
      then
        refuse
          (Printf.sprintf "/channels/%d" i)
          "channel %S names no emitter: add it to mayEmit.anyone, to the \
           channels of a role in mayEmit.roles, or to mayEmit.nobody. There is \
           no default."
          channel)
    (indexed reg.channels);
  Hashtbl.iter
    (fun ch kind ->
      if kind = "command" && Hashtbl.find_opt audience_of ch = Some "everyone"
      then
        refuse "/kind/command"
          "%S is kind command with audience everyone: a directive is not a \
           broadcast"
          ch)
    kind_of;
  (* A directive, or a declaration, of a channel the TypeScript EventMap does
     not carry is drift. *)
  List.iter
    (fun (pointer, list) ->
      List.iter
        (fun ch ->
          if not (List.mem ch reg.channel_order.event_map) then
            refuse pointer "%S is classified but not in channelOrder.eventMap"
              ch)
        list)
    [
      ("/kind/command", reg.kind.command);
      ("/audience/declared", reg.audience.declared);
      ("/inProcess/channels", reg.in_process.channels);
    ];
  let word_char c =
    match c with
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' -> true
    | _ -> false
  in
  List.iter
    (fun (pointer, field) ->
      if
        not
          (String.length field >= 2
          && field.[0] = '_'
          && (match field.[1] with
            | 'A' .. 'Z' | 'a' .. 'z' -> true
            | _ -> false)
          && String.for_all word_char field)
      then
        refuse pointer
          "is %S: it is a payload field the bus writes, so a name that begins \
           with \"_\" and a letter"
          field)
    [
      ("/trace/field", reg.trace.field);
      ("/stamps/emitter", reg.stamps.emitter);
      ("/stamps/roles", reg.stamps.roles);
    ];
  List.rev !problems

let markup =
  Re.compile (Re.Perl.re {|^(//|/\*|\*|#|--|- |[0-9]+\. )|\*/|\{@link|})

let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

let text at words =
  let refuse message = { Decode.file; pointer = at; message } in
  List.filter_map Fun.id
    [
      (if
         String.exists
           (function '\n' | '\r' | '\t' -> true | _ -> false)
           words
       then
         Some
           (refuse "breaks a line or holds a tab; a writer lays the text out")
       else None);
      (if
         String.trim words <> words || Re.execp (Re.compile (Re.str "  ")) words
       then
         Some
           (refuse
              "has a space at an end or two together: an indent or an alignment")
       else None);
      (if Re.execp markup words then
         Some (refuse "holds comment or list markup; a writer writes its own")
       else None);
    ]

let prose at (paragraphs : R.event_name_item list) =
  List.concat_map
    (fun (i, (paragraph : R.event_name_item)) ->
      match paragraph with
      | String words -> text (at / string_of_int i) words
      | Object { items } ->
          List.concat_map
            (fun (j, item) ->
              text (at / string_of_int i / "items" / string_of_int j) item)
            (indexed items))
    (indexed paragraphs)

let docs at ~first (docs : R.docs) =
  let trailing =
    if docs.trailing = "" then [] else text (at / "trailing") docs.trailing
  in
  let refuse pointer message = { Decode.file; pointer; message } in
  trailing
  @ List.concat_map
      (fun (i, (block : R.lead_item)) ->
        let where = at / "lead" / string_of_int i in
        match block with
        | String ->
            (if i = 0 && first then
               [ refuse where "breaks the listing before its first entry" ]
             else [])
            @
            if i > 0 && List.nth docs.lead (i - 1) = R.String then
              [ refuse where "breaks the listing where it is already broken" ]
            else []
        | Section { section } -> text (where / "section") section
        | Comment { comment } -> prose (where / "comment") comment
        | Doc { doc } -> prose (where / "doc") doc)
      (indexed docs.lead)

let channel_docs : R.channels_item -> R.docs * R.docs = function
  | Schema { docs; schema_docs; _ }
  | Envelope { docs; schema_docs; _ }
  | Stored_event { docs; schema_docs; _ }
  | Void { docs; schema_docs; _ }
  | Empty { docs; schema_docs; _ } ->
      (docs, schema_docs)

(* The registry's prose. *)
let prose_refusals (reg : R.t) =
  let first_of list =
    match list with
    | [] -> None
    | first :: _ ->
        List.find_map
          (fun (i, c) -> if name c = first then Some i else None)
          (indexed reg.channels)
  in
  let first_in_event_map = first_of reg.channel_order.event_map in
  let first_in_schemas = first_of reg.channel_order.schemas in
  let channels =
    List.concat_map
      (fun (i, c) ->
        let at = "" / "channels" / string_of_int i in
        let own, schema = channel_docs c in
        docs (at / "docs") ~first:(first_in_event_map = Some i) own
        @ docs (at / "schemaDocs") ~first:(first_in_schemas = Some i) schema)
      (indexed reg.channels)
  in
  let operations =
    List.concat_map
      (fun (i, (o : R.operations_item)) ->
        docs
          ("" / "operations" / string_of_int i / "docs")
          ~first:(i = 0) o.docs)
      (indexed reg.operations)
  in
  let named =
    let { R.event_name; enriched_events; channel_schemas; emittable_channel } =
      reg.docs
    in
    prose "/docs/eventName" event_name
    @ prose "/docs/enrichedEvents" enriched_events
    @ prose "/docs/channelSchemas" channel_schemas
    @ prose "/docs/emittableChannel" emittable_channel
  in
  let holders =
    prose "/audience/doc" reg.audience.doc
    @ prose "/effect/doc" reg.effect_.doc
    @ prose "/kind/doc" reg.kind.doc
    @ prose "/inProcess/doc" reg.in_process.doc
    @ prose "/instrument/doc" reg.instrument.doc
    @ List.concat_map
        (fun (i, (reason : R.takes_none_item)) ->
          text (Printf.sprintf "/instrument/takesNone/%d/why" i) reason.why)
        (indexed reg.instrument.takes_none)
  in
  channels @ operations @ named @ holders

(* Each operation's failure carries a CommandError: CommandError itself, or a
   component that composes it with allOf, as a client reads every failure. *)
let command_error = "https://xynolog.org/protocol/CommandError.json"

(* What an act was done with, one thing of it. *)
let instrument = "https://xynolog.org/protocol/Instrument.json"

let failures ~read_json (reg : R.t) =
  let channel ch = List.find_opt (fun c -> name c = ch) reg.channels in
  let composes schema =
    match read_json ("components/schemas/" ^ schema ^ ".json") with
    | Some (`Assoc members) -> (
        match List.assoc_opt "allOf" members with
        | Some (`List parts) ->
            List.exists
              (function
                | `Assoc [ ("$ref", `String ref) ] -> ref = command_error
                | _ -> false)
              parts
        | _ -> false)
    | _ -> false
  in
  List.filter_map
    (fun (i, (o : R.operations_item)) ->
      let refused carries =
        Some
          {
            Decode.file;
            pointer = Printf.sprintf "/operations/%d/failure" i;
            message =
              Printf.sprintf
                "%S, the failure of %s, carries %s, which neither is \
                 CommandError nor composes it with allOf: a client reads every \
                 failure as a CommandError"
                o.failure o.request carries;
          }
      in
      match channel o.failure with
      | None -> None
      | Some (Schema { schema; _ }) ->
          if schema = "CommandError" || composes schema then None
          else refused schema
      | Some _ -> refused "no schema")
    (indexed reg.operations)

(* What a payload holds can't be told from this component. *)
exception Unread of string

(* The payloads component [schema] allows, each by the component that states it
   and its members with their schemas: an object's own, those of each part of
   an [allOf] together, or those of each alternative of a [oneOf]. A [oneOf]
   beside an object's own members that names no other only narrows them. *)
let payloads ~read_json schema =
  let rec stated schema =
    match read_json ("components/schemas/" ^ schema ^ ".json") with
    | None -> raise (Unread schema)
    | Some json -> allowed schema json
  and part schema = function
    | `Assoc [ ("$ref", `String ref) ] ->
        stated (Filename.remove_extension (Filename.basename ref))
    | json -> allowed schema json
  and narrows members = function
    | `Assoc keywords ->
        List.for_all
          (function
            | "properties", `Assoc named ->
                List.for_all
                  (fun (name, _) -> List.mem_assoc name members)
                  named
            | ("required" | "not"), _ -> true
            | _ -> false)
          keywords
    | _ -> false
  and allowed schema json =
    let own name = Yojson.Safe.Util.member name json in
    match (own "allOf", own "oneOf", own "type", own "properties") with
    | _ when own "anyOf" <> `Null -> raise (Unread schema)
    | `List parts, `Null, `Null, `Null ->
        List.fold_left
          (fun together part ->
            List.concat_map
              (fun (_, held) ->
                List.map (fun (_, members) -> (schema, held @ members)) part)
              together)
          [ (schema, []) ]
          (List.map (part schema) parts)
    | `Null, `List alternatives, `Null, `Null ->
        List.concat_map (part schema) alternatives
    | `Null, `Null, `String "object", `Assoc members -> [ (schema, members) ]
    | `Null, `List alternatives, `String "object", `Assoc members
      when List.for_all (narrows members) alternatives ->
        [ (schema, members) ]
    | `Null, `Null, `String "object", `Null -> [ (schema, []) ]
    | _ -> raise (Unread schema)
  in
  match stated schema with
  | payloads -> Ok payloads
  | exception Unread component -> Error component

(* A list of Instrument, never empty: what the member that says one is. *)
let says_an_instrument schema =
  let own name = Yojson.Safe.Util.member name schema in
  match (own "type", own "items", own "minItems") with
  | `String "array", `Assoc [ ("$ref", `String ref) ], `Int least ->
      ref = instrument && least >= 1
  | _ -> false

(* Which channels take an instrument, the emitter's own word for what they did
   it with. *)
let instruments ~read_json (reg : R.t) =
  let refused pointer fmt =
    Printf.ksprintf (fun message -> Some { Decode.file; pointer; message }) fmt
  in
  let { R.field; takes; takes_none; _ } = reg.instrument in
  (* Of each channel that carries a schema: the schema, whether a payload is
     held to it, and what it allows. *)
  let read =
    List.map
      (function
        | R.Schema { channel; schema; validate; _ } ->
            ( channel,
              Some (schema, validate <> None, payloads ~read_json schema) )
        | c -> (name c, None))
      reg.channels
  in
  let payloads channel =
    match List.assoc_opt channel read with
    | Some (Some (_, _, Ok payloads)) -> payloads
    | _ -> []
  in
  let names_emitter channel =
    List.exists
      (fun (_, members) -> List.mem_assoc reg.stamps.emitter members)
      (payloads channel)
  in
  (* Why nothing sent on [channel] is anybody's act, when nothing is. *)
  let no_act channel =
    if List.mem channel reg.may_emit.nobody then Some "nobody may emit it"
    else if List.mem channel reg.effect_.writes || names_emitter channel then
      None
    else Some "it neither writes nor names its emitter"
  in
  let declared = List.map fst read in
  let listed =
    List.map
      (fun (i, channel) ->
        (`Takes, Printf.sprintf "/instrument/takes/%d" i, channel))
      (indexed takes)
    @ List.concat_map
        (fun (i, (reason : R.takes_none_item)) ->
          List.map
            (fun (j, channel) ->
              ( `None,
                Printf.sprintf "/instrument/takesNone/%d/channels/%d" i j,
                channel ))
            (indexed reason.channels))
        (indexed takes_none)
  in
  let side = function `Takes -> "takes" | `None -> "takesNone" in
  let place (i, (which, at, channel)) =
    let prior =
      List.find_map
        (fun (j, (which, _, other)) ->
          if j < i && other = channel then Some which else None)
        (indexed listed)
    in
    if not (List.mem channel declared) then
      refused at "names %S, which is not declared in channels[]" channel
    else
      match prior with
      | Some prior when prior = which ->
          refused at "instrument.%s lists %S more than once" (side which)
            channel
      | Some _ ->
          refused at
            "%S is declared both instrument.takes and instrument.takesNone: a \
             channel takes an instrument or it takes none"
            channel
      | None ->
          Option.bind (no_act channel) (fun why ->
              refused at "instrument.%s names %S, and %s: it is no one's act"
                (side which) channel why)
  in
  let disagrees (which, at, channel) =
    match List.assoc_opt channel read with
    | Some (None | Some (_, false, _)) ->
        Option.to_list
          (refused at
             "instrument.%s names %S, which has no validate schema: nothing \
              holds its payload to that"
             (side which) channel)
    | Some (Some (_, true, Ok payloads)) ->
        List.filter_map
          (fun (schema, members) ->
            match (which, List.assoc_opt field members) with
            | `Takes, None ->
                refused at "%S takes an instrument, and %s has no member %S"
                  channel schema field
            | `Takes, Some said when not (says_an_instrument said) ->
                refused at
                  "%S takes an instrument, and the member %S of %s is no list \
                   of Instrument that is never empty"
                  channel field schema
            | `None, Some _ ->
                refused at "%S takes no instrument, and %s has a member %S"
                  channel schema field
            | `Takes, Some _ | `None, None -> None)
          payloads
    | Some (Some (_, true, Error _)) | None -> []
  in
  let unsaid channel =
    if
      no_act channel = None
      && not (List.exists (fun (_, _, other) -> other = channel) listed)
    then
      refused "/instrument"
        "%S says nothing of an instrument: add it to instrument.takes, or to \
         the channels of a reason in instrument.takesNone. There is no \
         default."
        channel
    else None
  in
  (* A payload with the member, on a channel nobody's act is sent on: whoever
     sends it says what they used, and nothing records it. *)
  let astray (i, (channel, payload)) =
    match (payload, no_act channel) with
    | Some (_, _, Ok payloads), Some why
      when not (List.exists (fun (_, _, other) -> other = channel) listed) ->
        List.filter_map
          (fun (schema, members) ->
            if List.mem_assoc field members then
              refused
                (Printf.sprintf "/channels/%d/schema" i)
                "%S carries %s, which has a member %S, and %s: nothing would \
                 record what it was done with"
                channel schema field why
            else None)
          payloads
    | _ -> []
  in
  let unread (i, (channel, payload)) =
    match payload with
    | Some (schema, _, Error component) ->
        refused
          (Printf.sprintf "/channels/%d/schema" i)
          "%S carries %s, and whether that names an emitter or an instrument \
           can't be told: %s is neither an object stated by its members alone, \
           nor an allOf or a oneOf of such"
          channel schema component
    | _ -> None
  in
  match List.filter_map unread (indexed read) with
  | [] ->
      List.filter_map place (indexed listed)
      @ List.concat_map disagrees
          (List.filter (fun (_, _, channel) -> no_act channel = None) listed)
      @ List.filter_map unsaid declared
      @ List.concat_map astray (indexed read)
  | unread -> unread

let refusals ~read_json ~roles (reg : R.t) =
  lists ~roles reg @ failures ~read_json reg @ instruments ~read_json reg
  @ prose_refusals reg
