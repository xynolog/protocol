(* The inference tables agree with what they name.

   - inference/provider-keys.json says of each provider whether it takes a
     key, and what it is called: the providers InferenceProvider names, each
     once, and no other, and no two of them called one name.
   - inference/driver-cases.json names providers that always take a key, and
     every case's model is one of its models, each of one of its providers.
     Each provider has cases of its limits, its requests and its answers. No
     two cases of a list have one name. A case states what came of it once:
     the limits, the request or the answer read, or the failure. What fails
     fails in a row of worker/messages.json and, where it is one of a
     driver's own failures, as worker/failure-class-cases.json names it, and
     what is logged is a row there. An answer has one body, and a connection
     that ended unanswered none. A request asked again is waited for once
     before each asking but the first, for a most that is no less than its
     least, and a header that states a date is given the moment it states. A
     generation is counted with an outcome service-telemetry/telemetry.json
     gives it, and is always counted where its answer was read; what cannot be
     read, and nothing else, has a detail. *)

let keys = "inference/provider-keys.json"
let cases = "inference/driver-cases.json"
let messages = "worker/messages.json"
let classes = "worker/failure-class-cases.json"
let telemetry = "service-telemetry/telemetry.json"
let provider = "components/schemas/InferenceProvider.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let shown words = "[" ^ String.concat "," words ^ "]"
let text = function Some (`String s) -> Some s | _ -> None
let has pointer json = Option.is_some (at pointer json)

let rows file pointer read_json =
  match Option.bind (read_json file) (at pointer) with
  | Some (`List rows) -> rows
  | _ -> []

let members file pointer read_json =
  match Option.bind (read_json file) (at pointer) with
  | Some (`Assoc members) -> members
  | _ -> []

let names file pointer read_json =
  List.filter_map
    (fun row -> text (at "/name" row))
    (rows file pointer read_json)

(* The values [metric]'s rows give its attribute [key]. *)
let values metric key read_json =
  List.concat_map
    (fun row ->
      if text (at "/name" row) <> Some metric then []
      else
        match at "/attributes" row with
        | Some (`List attributes) ->
            List.concat_map
              (fun attribute ->
                match (text (at "/key" attribute), at "/values" attribute) with
                | Some named, Some (`List values) when named = key ->
                    List.filter_map (fun value -> text (Some value)) values
                | _ -> [])
              attributes
        | _ -> [])
    (rows telemetry "/metrics" read_json)

let driver_cases ~(read_json : string -> Yojson.Safe.t option) =
  let found = ref [] in
  let refuse pointer fmt =
    Printf.ksprintf
      (fun message ->
        found := { Decode.file = cases; pointer; message } :: !found)
      fmt
  in
  let keyed = members keys "/providers" read_json in
  let providers = List.map fst (members cases "/providers" read_json) in
  List.iter
    (fun name ->
      match Option.bind (List.assoc_opt name keyed) (at "/key") with
      | Some (`String "always") -> ()
      | _ ->
          refuse ("/providers" / name)
            "%s is no provider %s says always takes a key" name keys)
    providers;
  let models = members cases "/models" read_json in
  let provider_of model = text (at "/provider" model) in
  List.iter
    (fun (name, model) ->
      match provider_of model with
      | Some provider when not (List.mem provider providers) ->
          refuse
            ("/models" / name / "provider")
            "%s is none of this table's providers" provider
      | _ -> ())
    models;
  let failures =
    List.filter_map
      (fun case -> text (at "/failure/name" case))
      (rows classes "/cases" read_json)
  in
  let named_in section = names messages ("/" ^ section) read_json in
  let errors = named_in "errors" in
  let refused = named_in "factory" in
  let logged = named_in "logged" in
  let details = named_in "details" in
  let outcomes =
    values "xynolog.inference.calls" "inference.outcome" read_json
  in
  let each ?(of_a_model = true) list check =
    let stated = rows cases ("/" ^ list) read_json in
    List.iteri
      (fun i case ->
        let pointer = "/" ^ (list / string_of_int i) in
        (match text (at "/name" case) with
        | Some name
          when List.length
                 (List.filter
                    (fun other -> text (at "/name" other) = Some name)
                    stated)
               > 1 ->
            refuse (pointer / "name") "%s names another case too" name
        | _ -> ());
        (match text (at "/model" case) with
        | Some model when not (List.mem_assoc model models) ->
            refuse (pointer / "model") "%s is none of this table's models" model
        | _ -> ());
        (match text (at "/failure/raises" case) with
        | Some raises when not (List.mem raises failures) ->
            refuse
              (pointer / "failure" / "raises")
              "%s is no failure %s names" raises classes
        | _ -> ());
        (match at "/logged" case with
        | Some (`List names) ->
            List.iteri
              (fun at name ->
                match text (Some name) with
                | Some name when not (List.mem name logged) ->
                    refuse
                      (pointer / "logged" / string_of_int at)
                      "%s is no row %s logs" name messages
                | _ -> ())
              names
        | _ -> ());
        check pointer case)
      stated;
    if of_a_model then
      let asked =
        List.filter_map
          (fun case ->
            Option.bind
              (Option.bind
                 (text (at "/model" case))
                 (fun model -> List.assoc_opt model models))
              provider_of)
          stated
      in
      List.iter
        (fun provider ->
          if not (List.mem provider asked) then
            refuse ("/" ^ list) "it has no case of the provider %s" provider)
        providers
  in
  let fails_in section pointer case =
    match text (at "/failure/row" case) with
    | Some row when not (List.mem row section) ->
        refuse
          (pointer / "failure" / "row")
          "%s is no row of %s that a case here fails in" row messages
    | _ -> ()
  in
  (* [came] is each way a case states what came of it, its failure aside. *)
  let comes_of came pointer case =
    fails_in errors pointer case;
    let stated =
      List.filter (fun member -> has ("/" ^ member) case) (came @ [ "failure" ])
    in
    if List.length stated <> 1 then
      refuse pointer "what came of it is stated by %s, and not by one of %s"
        (shown stated)
        (shown (came @ [ "failure" ]))
  in
  let fails_there pointer case =
    match text (at "/fails" case) with
    | Some row when not (List.mem row errors) ->
        refuse (pointer / "fails") "%s is no error of %s" row messages
    | _ -> ()
  in
  (* An answer has one body, and no answer none. *)
  let one_body pointer case =
    let bodies =
      List.filter
        (fun member -> has ("/" ^ member) case)
        [ "answer"; "answerText" ]
    in
    if List.length bodies <> if has "/status" case then 1 else 0 then
      refuse pointer "an answer has a status and one body, and this has %s"
        (shown bodies)
  in
  each "unmade" ~of_a_model:false (fails_in refused);
  each "limits" (fun pointer case ->
      comes_of [ "limits" ] pointer case;
      one_body pointer case);
  each "requests" (fun pointer case ->
      comes_of [ "body" ] pointer case;
      if has "/path" case <> has "/body" case then
        refuse pointer "a path and a body are of one request");
  each "answers" (fun pointer case ->
      comes_of [ "text"; "elements" ] pointer case;
      one_body pointer case);
  each "askings" ~of_a_model:false (fun pointer case ->
      (match (at "/answers" case, at "/leastWaitsMs" case) with
      | Some (`List answers), Some (`List waits)
        when List.length answers <> List.length waits + 1 ->
          refuse (pointer / "leastWaitsMs") "%d askings are parted by %d waits"
            (List.length answers) (List.length waits)
      | _ -> ());
      (match (at "/leastWaitsMs" case, at "/mostWaitsMs" case) with
      | Some (`List least), Some (`List most)
        when List.length least <> List.length most
             || List.exists2
                  (fun least most ->
                    match (least, most) with
                    | `Int least, `Int most -> most < least
                    | _ -> false)
                  least most ->
          refuse (pointer / "mostWaitsMs")
            "each is the most of a wait `leastWaitsMs` has, and no less than it"
      | _ -> ());
      List.iteri
        (fun i answer ->
          let dated =
            match at "/headers" answer with
            | Some (`Assoc headers) ->
                List.exists (fun (_, value) -> value = `String "{date}") headers
            | _ -> false
          in
          if dated <> has "/dateIn" answer then
            refuse
              (pointer / "answers" / string_of_int i)
              "a header is a `{date}` where there is a dateIn, and nowhere else")
        (match at "/answers" case with
        | Some (`List answers) -> answers
        | _ -> []);
      (match text (at "/provider" case) with
      | Some provider when not (List.mem provider providers) ->
          refuse (pointer / "provider") "%s is none of this table's providers"
            provider
      | _ -> ());
      fails_there pointer case);
  each "counted" ~of_a_model:false (fun pointer case ->
      fails_there pointer case;
      (match text (at "/detail" case) with
      | Some detail when not (List.mem detail details) ->
          refuse (pointer / "detail") "%s is no detail of %s" detail messages
      | _ -> ());
      if has "/detail" case <> (text (at "/fails" case) = Some "unreadable")
      then
        refuse pointer
          "a generation has a detail where it is `unreadable`, and nowhere else";
      match text (at "/outcome" case) with
      | Some outcome when not (List.mem outcome outcomes) ->
          refuse (pointer / "outcome") "%s is no outcome %s counts" outcome
            telemetry
      | None when not (has "/fails" case) ->
          refuse pointer "a generation whose answer is read is counted"
      | _ -> ());
  List.rev !found

let refusals ~(read_json : string -> Yojson.Safe.t option) =
  let named =
    match Option.bind (read_json provider) (at "/enum") with
    | Some (`List values) ->
        List.filter_map (function `String s -> Some s | _ -> None) values
    | _ -> []
  in
  let members =
    match Option.bind (read_json keys) (at "/providers") with
    | Some (`Assoc members) -> members
    | _ -> []
  in
  let stated = List.sort compare (List.map fst members) in
  let named = List.sort compare named in
  let unnamed =
    if stated = named then []
    else
      [
        {
          Decode.file = keys;
          pointer = "/providers";
          message =
            Printf.sprintf
              "the providers are %s, and InferenceProvider's are %s"
              (shown stated) (shown named);
        };
      ]
  in
  let called =
    List.filter_map
      (fun (name, entry) ->
        match at "/called" entry with
        | Some (`String called) -> Some (name, called)
        | _ -> None)
      members
  in
  let called_twice =
    List.concat
      (List.mapi
         (fun i (name, words) ->
           match
             List.find_opt
               (fun (_, earlier) -> earlier = words)
               (List.filteri (fun j _ -> j < i) called)
           with
           | Some (first, _) ->
               [
                 {
                   Decode.file = keys;
                   pointer = "/providers" / name / "called";
                   message =
                     Printf.sprintf "%s is what %s is called" words first;
                 };
               ]
           | None -> [])
         called)
  in
  unnamed @ called_twice @ driver_cases ~read_json
