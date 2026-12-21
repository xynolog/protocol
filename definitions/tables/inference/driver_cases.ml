open Xynolog_protocol_schema
open Xynolog_protocol
open Tables.Inference_driver_cases

(* ── What other tables own ───────────────────────────────────────────── *)

let messages = snd (Author.lower Worker.Messages.v)

let called provider =
  let named (name, _) =
    Tables.Inference_provider_keys.inference_provider_value name
    = inference_provider_value provider
  in
  (snd (List.find named (snd (Author.lower Provider_keys.v)).providers)).called

(* [text], each [{name}] of [holes] in it filled. Refused where one it has is
   left, or one given is not in it. *)
let filled text holes =
  let fill text (name, value) =
    let hole = Re.compile (Re.str ("{" ^ name ^ "}")) in
    if not (Re.execp hole text) then
      failwith (Printf.sprintf "%S has no {%s}" text name);
    Re.replace_string hole ~by:value text
  in
  let left = Re.compile (Re.Perl.re "\\{[A-Za-z]+\\}") in
  if List.length (Re.all left text) <> List.length holes then
    failwith (Printf.sprintf "%S is given %d words" text (List.length holes));
  List.fold_left fill text holes

let row what name rows named =
  match List.find_opt (fun r -> named r = name) rows with
  | Some found -> found
  | None -> failwith (Printf.sprintf "worker/messages has no %s %s" what name)

let detail name holes =
  let found =
    row "detail" name messages.details
      (fun (r : Tables.Worker_messages.details_item) -> r.name)
  in
  filled found.detail holes

let source provider =
  (row "said"
     ("limits-from-" ^ inference_provider_value provider)
     messages.said
     (fun (r : Tables.Worker_messages.said_item) -> r.name))
    .said

let wait name holes =
  let found =
    row "wait" name messages.waits
      (fun (r : Tables.Worker_messages.waits_item) -> r.name)
  in
  filled found.said holes

let why_withheld name holes =
  let found =
    row "stop detail" name messages.stop_details
      (fun (r : Tables.Worker_messages.stop_details_item) -> r.name)
  in
  filled found.said holes

(* A failure in the words of the row [name] of [errors]. *)
let failed ?raises ?status ?stop_reason name holes =
  let found =
    row "error" name messages.errors
      (fun (r : Tables.Worker_messages.errors_item) -> r.name)
  in
  { row = name; says = filled found.error holes; raises; status; stop_reason }

let unreadable ~stop_reason detail =
  failed ~raises:"StructuredReadError" ~stop_reason "unreadable"
    [ ("detail", detail); ("stopReason", stop_reason) ]

let withheld ?(why = "") reason =
  failed ~raises:"ProviderWithheldError" "withheld"
    [ ("reason", reason); ("why", why) ]

(* Each element a service asks a model for, by its format's name, as the
   table that states it writes it. *)
let elements_of json =
  match Yojson.Safe.Util.member "formats" json with
  | `List rows ->
      List.map
        (fun row ->
          Yojson.Safe.Util.(to_string (member "name" row), member "element" row))
        rows
  | _ -> failwith "an answer-formats table states no formats"

let formats =
  List.map
    (fun (name, element) ->
      (({ service = Worker; format = name } : elements), element))
    (elements_of
       (Tables.Worker_answer_formats.encode
          (snd (Author.lower Worker.Answer_formats.v))))
  @ List.map
      (fun (name, element) ->
        (({ service = Librarian; format = name } : elements), element))
      (elements_of
         (Tables.Librarian_answer_formats.encode
            (snd (Author.lower Librarian.Answer_formats.v))))

(* ── The models ──────────────────────────────────────────────────────── *)

let facts ?accepts_temperature ?holds_to_schema ?thinking_off ?efforts
    ?least_budget ?max_input_tokens provider context_tokens max_output_tokens =
  {
    provider;
    context_tokens;
    max_input_tokens;
    max_output_tokens;
    accepts_temperature;
    holds_to_schema;
    thinking_off;
    efforts;
    least_budget;
  }

let gemini = facts Google 1048576 65536
let gpt = facts Openai 400000 128000
let together = facts Together 262144 16384

(* Every effort, from the least. *)
let efforts = [ "none"; "minimal"; "low"; "medium"; "high"; "xhigh"; "max" ]

(* Each effort but the greatest, and the one next over it. *)
let rec neighbours = function
  | least :: (next :: _ as rest) -> (least, next) :: neighbours rest
  | _ -> []

let between least next = Printf.sprintf "gpt-from-%s-to-%s" least next

let models =
  List.map
    (fun (least, next) ->
      (between least next, facts Openai 400000 128000 ~efforts:[ next; least ]))
    (neighbours efforts)
  @ [
      ( "gemini-by-level",
        facts Google 1048576 65536 ~accepts_temperature:true
          ~holds_to_schema:true
          ~efforts:[ "high"; "low"; "medium" ]
          ~least_budget:128 );
      ("gemini-by-extra-high", facts Google 1048576 65536 ~efforts:[ "xhigh" ]);
      ("gemini-by-no-level", facts Google 1048576 65536 ~efforts:[ "max" ]);
      ("gemini-from-none", facts Google 1048576 65536 ~efforts:[ "none"; "low" ]);
      ( "gemini-by-toggle-alone",
        facts Google 1048576 65536 ~thinking_off:() ~efforts:[ "max" ] );
      ( "gemini-by-nothing-alone",
        facts Google 1048576 65536 ~efforts:[ "none" ] ~least_budget:0 );
      ( "gemini-by-toggle",
        facts Google 1048576 65536 ~accepts_temperature:true ~thinking_off:()
          ~efforts:[ "low"; "high" ] );
      ("gemini-by-nothing", facts Google 1048576 65536 ~least_budget:0);
      ( "gemini-by-budget",
        facts Google 1048576 65536 ~accepts_temperature:false
          ~holds_to_schema:false ~least_budget:512 );
      ("gemini-plain", gemini);
      ("gemini/plain", gemini);
      ( "gpt-by-effort",
        facts Openai 400000 128000 ~accepts_temperature:true
          ~holds_to_schema:true
          ~efforts:[ "medium"; "high"; "low" ] );
      ( "gpt-by-no-effort",
        facts Openai 400000 128000 ~accepts_temperature:true
          ~holds_to_schema:true ~efforts:[ "none"; "low"; "high" ] );
      ( "gpt-without-temperature",
        facts Openai 400000 128000 ~accepts_temperature:false
          ~holds_to_schema:false ~efforts:[ "none"; "high" ] );
      ( "gpt-with-temperature",
        facts Openai 128000 16384 ~accepts_temperature:true );
      ("gpt-plain", gpt);
      ("gpt-of-less-input", facts Openai 400000 128000 ~max_input_tokens:272000);
      ( "standin/by-toggle",
        facts Together 262144 16384 ~accepts_temperature:true
          ~holds_to_schema:true ~thinking_off:() ~efforts:[ "low"; "high" ] );
      ( "standin/by-effort",
        facts Together 131072 131072 ~accepts_temperature:true
          ~efforts:[ "high"; "low" ] );
      ( "standin/without-temperature",
        facts Together 262144 16384 ~accepts_temperature:false
          ~holds_to_schema:false );
      ("standin/plain", together);
      ( "standin/of-less-input",
        facts Together 1048576 65536 ~max_input_tokens:1000000 );
    ]

(* ── Limits ──────────────────────────────────────────────────────────── *)

let learned ?accepts_temperature context_tokens max_output_tokens =
  `Assoc
    ([
       ("contextTokens", `Int context_tokens);
       ("maxOutputTokens", `Int max_output_tokens);
     ]
    @
    match accepts_temperature with
    | Some accepts -> [ ("acceptsTemperature", `Bool accepts) ]
    | None -> [])

let limits_case ?(asked = []) ?status ?answer ?answer_text ?limits ?failure
    ?(logged = []) name model why : limits_item =
  {
    why;
    name;
    model;
    asked;
    status;
    answer;
    answer_text;
    limits;
    failure;
    logged;
  }

let unstated provider model =
  failed "limits-unstated" [ ("model", model); ("source", source provider) ]

let refused_limits provider model status message =
  failed ~raises:"ProviderStatusError" ~status "limits-refused"
    [
      ("model", model);
      ("source", source provider);
      ("status", string_of_int status);
      ("message", message);
    ]

(* [model] as one segment of a path. *)
let segment model =
  String.concat ""
    (List.map
       (function
         | ('A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '.' | '_' | '~') as c
           ->
             String.make 1 c
         | '/' -> "%2F"
         | c -> failwith (Printf.sprintf "how a path has %C is not stated" c))
       (List.of_seq (String.to_seq model)))

let of_gemini ?status ?answer ?answer_text ?limits ?failure ?logged
    ?(askings = 1) name model why =
  limits_case ?status ?answer ?answer_text ?limits ?failure ?logged name model
    why
    ~asked:(List.init askings (fun _ -> "GET /v1beta/models/" ^ segment model))

let gemini_states members =
  `Assoc (("name", `String "models/standin") :: members)

let of_together ?status ?answer ?answer_text ?limits ?failure ?logged name model
    why =
  limits_case ?status ?answer ?answer_text ?limits ?failure ?logged name model
    why ~asked:[ "GET /models" ]

let listed id members = `Assoc (("id", `String id) :: members)

let limits =
  [
    of_gemini "google-states-both" "gemini-by-level" ~status:200
      ~answer:
        (gemini_states
           [
             ("inputTokenLimit", `Int 1000000);
             ("outputTokenLimit", `Int 65000);
             ("temperature", `Int 1);
           ])
      ~limits:(learned 1000000 65000 ~accepts_temperature:true)
      "Google's two ceilings are the provider's, whatever the catalogue says \
       of the model's, and whether it takes a temperature is the catalogue's \
       word: the default Google states is no answer to it";
    of_gemini "google-temperature-unsaid" "gemini-plain" ~status:200
      ~answer:
        (gemini_states
           [
             ("inputTokenLimit", `Int 1048576); ("outputTokenLimit", `Int 65536);
           ])
      ~limits:(learned 1048576 65536)
      "where the catalogue does not say whether the model takes a temperature, \
       nothing is claimed of it";
    of_gemini "google-states-one" "gemini-by-level" ~status:200
      ~answer:(gemini_states [ ("inputTokenLimit", `Int 1048576) ])
      ~failure:(unstated Google "gemini-by-level")
      "a ceiling Google leaves out is not taken from the other, or from the \
       catalogue";
    of_gemini "google-states-none-of-one" "gemini-by-level" ~status:200
      ~answer:
        (gemini_states
           [ ("inputTokenLimit", `Int 1048576); ("outputTokenLimit", `Int 0) ])
      ~failure:(unstated Google "gemini-by-level")
      "nor is a ceiling of nothing one";
    of_gemini "google-answers-no-json" "gemini-by-level" ~status:200
      ~answer_text:"<html>"
      ~failure:(unstated Google "gemini-by-level")
      "an answer that is no JSON states no limits";
    of_gemini "google-named-with-a-slash" "gemini/plain" ~status:200
      ~answer:
        (gemini_states
           [
             ("inputTokenLimit", `Int 1048576); ("outputTokenLimit", `Int 65536);
           ])
      ~limits:(learned 1048576 65536)
      "a model's name is one segment of the path, whatever it holds";
    of_gemini "google-never-answers" "gemini-by-level" ~askings:3
      ~failure:
        (failed "limits-unanswered"
           [ ("model", "gemini-by-level"); ("source", source Google) ])
      "a connection that ends unanswered on every asking leaves the limits \
       unanswered";
    of_gemini "google-refuses" "gemini-by-level" ~status:403
      ~answer:
        (`Assoc
           [
             ( "error",
               `Assoc
                 [
                   ("code", `Int 403);
                   ("message", `String "the key is not valid");
                   ("status", `String "PERMISSION_DENIED");
                 ] );
           ])
      ~failure:
        (refused_limits Google "gemini-by-level" 403 "the key is not valid")
      "the error says the status and the words of the body's error.message";
    limits_case "openai-temperature-with-effort" "gpt-by-effort"
      ~limits:(learned 400000 128000 ~accepts_temperature:false)
      "OpenAI states no limits, so it is asked nothing and both are the \
       catalogue's. A model whose least effort is not none is never sent a \
       temperature, though the catalogue says it takes one";
    limits_case "openai-temperature-without-effort" "gpt-by-no-effort"
      ~limits:(learned 400000 128000 ~accepts_temperature:true)
      "a model whose least effort is none takes the temperature the catalogue \
       says it takes";
    limits_case "openai-temperature-unsaid" "gpt-plain"
      ~limits:(learned 400000 128000)
      "where the catalogue does not say, nothing is claimed";
    limits_case "openai-takes-less-than-its-window" "gpt-of-less-input"
      ~limits:(learned 272000 128000)
      "of a model that takes less input than its window, what is stated is the \
       most it takes: a prompt over that is refused, though the window has \
       room for it";
    of_together "together-states-a-window" "standin/by-toggle" ~status:200
      ~answer:
        (`List
           [
             listed "standin/plain" [ ("context_length", `Int 4096) ];
             listed "standin/by-toggle" [ ("context_length", `Int 131072) ];
           ])
      ~limits:(learned 131072 16384 ~accepts_temperature:true)
      "the window is that of the model's own entry in the list, and what it \
       writes is the catalogue's, which Together does not state";
    of_together "together-window-under-the-ceiling" "standin/by-effort"
      ~status:200
      ~answer:
        (`List [ listed "standin/by-effort" [ ("context_length", `Int 32768) ] ])
      ~limits:(learned 32768 32768 ~accepts_temperature:true)
      "what it writes is never stated as more than the window it shares";
    of_together "together-takes-less-than-its-window" "standin/of-less-input"
      ~status:200
      ~answer:
        (`List
           [
             listed "standin/of-less-input" [ ("context_length", `Int 1048576) ];
           ])
      ~limits:(learned 1000000 65536)
      "Together states a window, and the most input a model takes is the \
       catalogue's word";
    of_together "together-window-under-the-input" "standin/of-less-input"
      ~status:200
      ~answer:
        (`List
           [
             listed "standin/of-less-input" [ ("context_length", `Int 524288) ];
           ])
      ~limits:(learned 524288 65536)
      "a window under the most input the catalogue says the model takes is the \
       lesser of the two, and is what is stated";
    of_together "together-no-temperature" "standin/without-temperature"
      ~status:200
      ~answer:
        (`List
           [
             listed "standin/without-temperature"
               [ ("context_length", `Int 262144) ];
           ])
      ~limits:(learned 262144 16384 ~accepts_temperature:false)
      "the catalogue says whether a Together model takes a temperature, and \
       not only that it says";
    of_together "together-states-no-window" "standin/plain" ~status:200
      ~answer:(`List [ listed "standin/plain" [ ("context_length", `Null) ] ])
      ~limits:(learned 262144 16384) ~logged:[ "together-window" ]
      "a model listed without a window has the catalogue's, and that is logged";
    of_together "together-states-no-window-and-takes-less"
      "standin/of-less-input" ~status:200
      ~answer:
        (`List [ listed "standin/of-less-input" [ ("context_length", `Null) ] ])
      ~limits:(learned 1000000 65536) ~logged:[ "together-window" ]
      "a window that is the catalogue's is held to the most input the model \
       takes too, and what is logged is the window";
    of_together "together-states-a-window-of-nothing" "standin/plain"
      ~status:200
      ~answer:(`List [ listed "standin/plain" [ ("context_length", `Int 0) ] ])
      ~limits:(learned 262144 16384) ~logged:[ "together-window" ]
      "a window of nothing is none stated";
    of_together "together-states-a-window-of-no-whole-number" "standin/plain"
      ~status:200
      ~answer:
        (`List [ listed "standin/plain" [ ("context_length", `Float 4096.5) ] ])
      ~limits:(learned 262144 16384) ~logged:[ "together-window" ]
      "and so is one that is no whole number";
    of_together "together-refuses" "standin/plain" ~status:401
      ~answer:
        (`Assoc
           [ ("error", `Assoc [ ("message", `String "the key is not valid") ]) ])
      ~failure:
        (refused_limits Together "standin/plain" 401 "the key is not valid")
      "the error says the status and the words of the body's error.message";
    of_together "together-answers-no-json" "standin/plain" ~status:200
      ~answer_text:"<html>"
      ~failure:(unstated Together "standin/plain")
      "an answer that is no JSON states no limits";
    of_together "together-lacks-the-model" "standin/plain" ~status:200
      ~answer:
        (`List
           [ listed "standin/by-effort" [ ("context_length", `Int 131072) ] ])
      ~failure:(unstated Together "standin/plain")
      "a model Together does not list is not given the catalogue's window: \
       there is no such model to ask";
    of_together "together-answers-no-list" "standin/plain" ~status:200
      ~answer:(`Assoc [ ("data", `List [ listed "standin/plain" [] ]) ])
      ~failure:(unstated Together "standin/plain")
      "Together's list is an array, and nothing is read of anything else";
  ]

(* ── Requests ────────────────────────────────────────────────────────── *)

let prompt = "Which engine did Babbage design?"

let request ?elements ?path ?body ?failure ?(max_tokens = 500) name model why :
    requests_item =
  {
    why;
    name;
    model;
    prompt;
    max_tokens;
    temperature = 0.7;
    elements;
    path;
    body;
    failure;
  }

let temperature = ("temperature", `Float 0.7)
let array_of element = `Assoc [ ("type", `String "array"); ("items", element) ]

let of_google ?elements ?(max_tokens = 500) ?(config = []) name model why =
  request ?elements ~max_tokens name model why
    ~path:("/v1beta/models/" ^ segment model ^ ":generateContent")
    ~body:
      [
        ( "contents",
          `List
            [
              `Assoc
                [
                  ("role", `String "user");
                  ("parts", `List [ `Assoc [ ("text", `String prompt) ] ]);
                ];
            ] );
        ("store", `Bool false);
        ( "generationConfig",
          `Assoc (("maxOutputTokens", `Int max_tokens) :: config) );
      ]

let thinking member value = ("thinkingConfig", `Assoc [ (member, value) ])

let of_openai ?elements ?(max_tokens = 500) ?(members = []) name model why =
  request ?elements ~max_tokens name model why ~path:"/responses"
    ~body:
      ([
         ("model", `String model);
         ("input", `String prompt);
         ("max_output_tokens", `Int max_tokens);
         ("store", `Bool false);
       ]
      @ members)

let effort least = ("reasoning", `Assoc [ ("effort", `String least) ])

(* [element] as OpenAI holds a reply to it: every property required, and one
   that may be left out taking null in its place. *)
let strict element =
  let open Yojson.Safe.Util in
  let required = List.map to_string (to_list (member "required" element)) in
  let properties = to_assoc (member "properties" element) in
  let property (name, schema) =
    match schema with
    | `Assoc [ ("type", `String kind) ] when List.mem name required ->
        (name, `Assoc [ ("type", `String kind) ])
    | `Assoc [ ("type", `String kind) ] ->
        (name, `Assoc [ ("type", `List [ `String kind; `String "null" ]) ])
    | _ ->
        failwith
          (Printf.sprintf
             "%s is no property of one type alone, and OpenAI's form of it is \
              not stated"
             name)
  in
  `Assoc
    [
      ("type", `String "object");
      ("properties", `Assoc (List.map property properties));
      ("required", `List (List.map (fun (name, _) -> `String name) properties));
      ("additionalProperties", `Bool false);
    ]

let strict_array element =
  ( "text",
    `Assoc
      [
        ( "format",
          `Assoc
            [
              ("type", `String "json_schema");
              ("name", `String "elements");
              ("strict", `Bool true);
              ( "schema",
                `Assoc
                  [
                    ("type", `String "object");
                    ( "properties",
                      `Assoc [ ("elements", array_of (strict element)) ] );
                    ("required", `List [ `String "elements" ]);
                    ("additionalProperties", `Bool false);
                  ] );
            ] );
      ] )

let of_together_model ?elements ?(max_tokens = 500) ?(members = []) name model
    why =
  request ?elements ~max_tokens name model why ~path:"/chat/completions"
    ~body:
      ([
         ("model", `String model);
         ( "messages",
           `List
             [
               `Assoc [ ("role", `String "user"); ("content", `String prompt) ];
             ] );
         ("max_tokens", `Int max_tokens);
       ]
      @ members)

let no_reasoning = ("reasoning", `Assoc [ ("enabled", `Bool false) ])

let held_to_array element =
  ( "response_format",
    `Assoc
      [
        ("type", `String "json_schema");
        ( "json_schema",
          `Assoc [ ("name", `String "elements"); ("schema", array_of element) ]
        );
      ] )

(* A request for an array of each element a service asks for. *)
let of_each_format provider ask =
  List.map
    (fun ((elements : elements), element) ->
      ask ~elements
        (Printf.sprintf "%s-array-of-%s"
           (inference_provider_value provider)
           elements.format)
        (Printf.sprintf "an array of the %s's %s, as %s is asked for one"
           (service_value elements.service)
           elements.format (called provider))
        element)
    formats

let unsaid name model why =
  request name model why
    ~elements:{ service = Worker; format = "highlighting" }
    ~failure:
      (failed ~raises:"StructuredUnsupportedError"
         "catalogue-no-structured-outputs"
         [ ("model", model) ])

let requests =
  [
    of_google "google-least-level" "gemini-by-level"
      ~config:[ temperature; thinking "thinkingLevel" (`String "LOW") ]
      "the least level of those named, in whatever order, and never a budget \
       beside it";
    of_google "google-extra-high" "gemini-by-extra-high"
      ~config:[ thinking "thinkingLevel" (`String "XHIGH") ]
      "every level Google's API has is sent where it is the least";
    of_google "google-thinking-off" "gemini-by-toggle"
      ~config:[ temperature; thinking "thinkingBudget" (`Int 0) ]
      "thinking that can be turned off is, by a budget of nothing, whatever \
       levels are named";
    of_google "google-budget-of-nothing" "gemini-by-nothing"
      ~config:[ thinking "thinkingBudget" (`Int 0) ]
      "a budget that can be nothing is";
    of_google "google-least-budget" "gemini-by-budget"
      ~config:[ thinking "thinkingBudget" (`Int 512) ]
      "with no level named, the least budget; and no temperature to a model \
       that refuses one";
    of_google "google-nothing-said" "gemini-plain"
      "a model the catalogue says nothing of is sent no thinking setting and \
       no temperature";
    of_google "google-toggle-before-a-level" "gemini-by-toggle-alone"
      ~config:[ thinking "thinkingBudget" (`Int 0) ]
      "a model whose thinking can be turned off needs no level, so one it has \
       no level for is no bar";
    of_google "google-nothing-before-a-level" "gemini-by-nothing-alone"
      ~config:[ thinking "thinkingBudget" (`Int 0) ]
      "nor does one whose budget can be nothing";
    of_google "google-longer-than-the-ceiling" "gemini-plain" ~max_tokens:200000
      "the length asked for is sent as it is, whatever the model's ceiling";
    of_google "google-named-with-a-slash" "gemini/plain"
      "a model's name is one segment of the path, whatever it holds";
  ]
  @ of_each_format Google (fun ~elements name why element ->
      of_google ~elements name "gemini-by-level" why
        ~config:
          [
            temperature;
            thinking "thinkingLevel" (`String "LOW");
            ("responseMimeType", `String "application/json");
            ("responseJsonSchema", array_of element);
          ])
  @ [
      unsaid "google-array-refused" "gemini-by-budget"
        "a model the catalogue says holds no reply to a schema is not asked";
      unsaid "google-array-unsaid" "gemini-plain"
        "nor is one the catalogue does not say it of";
      of_openai "openai-least-effort" "gpt-by-effort"
        ~members:[ effort "low" ]
        "the least effort of those named, in whatever order, and no \
         temperature beside one that is not none";
      of_openai "openai-no-effort" "gpt-by-no-effort"
        ~members:[ effort "none"; temperature ]
        "an effort of none is sent, and a temperature with it";
      of_openai "openai-no-temperature" "gpt-without-temperature"
        ~members:[ effort "none" ]
        "no temperature to a model that refuses one";
      of_openai "openai-no-reasoning" "gpt-with-temperature"
        ~members:[ temperature ] "a model with no effort named is sent none";
      of_openai "openai-nothing-said" "gpt-plain"
        "a model the catalogue says nothing of is sent neither";
      of_openai "openai-longer-than-the-ceiling" "gpt-plain" ~max_tokens:200000
        "the length asked for is sent as it is, whatever the model's ceiling";
    ]
  @ List.map
      (fun (least, next) ->
        of_openai
          (Printf.sprintf "openai-%s-under-%s" least next)
          (between least next)
          ~members:[ effort least ]
          (Printf.sprintf "%s is less than %s" least next))
      (neighbours efforts)
  @ of_each_format Openai (fun ~elements name why element ->
      of_openai ~elements name "gpt-by-effort" why
        ~members:[ effort "low"; strict_array element ])
  @ [
      unsaid "openai-array-refused" "gpt-without-temperature"
        "a model the catalogue says holds no reply to a schema is not asked";
      unsaid "openai-array-unsaid" "gpt-plain"
        "and neither is one it does not say holds a reply to a schema";
      of_together_model "together-thinking-off" "standin/by-toggle"
        ~members:[ temperature; no_reasoning ]
        "thinking that can be turned off is, and no effort is sent beside it";
      of_together_model "together-least-effort" "standin/by-effort"
        ~members:[ temperature; ("reasoning_effort", `String "low") ]
        "with no way to turn it off, the least effort of those named";
      of_together_model "together-no-temperature" "standin/without-temperature"
        "no temperature to a model that refuses one";
      of_together_model "together-nothing-said" "standin/plain"
        "a model the catalogue says nothing of is sent neither, and no \
         temperature";
      of_together_model "together-longer-than-the-ceiling" "standin/plain"
        ~max_tokens:200000
        "the length asked for is sent as it is, whatever the model's ceiling";
    ]
  @ of_each_format Together (fun ~elements name why element ->
      of_together_model ~elements name "standin/by-toggle" why
        ~members:[ temperature; no_reasoning; held_to_array element ])
  @ [
      unsaid "together-array-refused" "standin/without-temperature"
        "a model the catalogue says holds no reply to a schema is not asked";
      unsaid "together-array-unsaid" "standin/plain"
        "a model the catalogue does not say holds a reply to a schema is not \
         asked";
    ]

(* ── Answers ─────────────────────────────────────────────────────────── *)

let had ?status ?answer ?answer_text ?text ?elements ?stop_reason ?input_tokens
    ?output_tokens ?failure ?(structured = false) ~logged name model why :
    answers_item =
  {
    why;
    name;
    model;
    structured;
    status;
    answer;
    answer_text;
    text;
    elements;
    stop_reason;
    input_tokens;
    output_tokens;
    failure;
    logged;
  }

let answered ?text ?elements ?stop_reason ?input_tokens ?output_tokens ?failure
    ?structured ~logged name model answer why =
  had ?text ?elements ?stop_reason ?input_tokens ?output_tokens ?failure
    ?structured ~logged ~status:200 ~answer name model why

let words = "The Analytical Engine."
let highlight = [ ("exact", `String "the first program") ]
let array = Yojson.Safe.to_string (`List [ `Assoc highlight ])

let candidate ?reason ?message parts =
  `Assoc
    ([
       ("content", `Assoc [ ("role", `String "model"); ("parts", `List parts) ]);
     ]
    @ (match reason with
      | Some reason -> [ ("finishReason", `String reason) ]
      | None -> [])
    @
    match message with
    | Some message -> [ ("finishMessage", `String message) ]
    | None -> [])

let part text = `Assoc [ ("text", `String text) ]
let thought text = `Assoc [ ("text", `String text); ("thought", `Bool true) ]

let google_says ?thoughts candidates =
  `Assoc
    [
      ("candidates", `List candidates);
      ( "usageMetadata",
        `Assoc
          ([ ("promptTokenCount", `Int 12); ("candidatesTokenCount", `Int 5) ]
          @
          match thoughts with
          | Some n -> [ ("thoughtsTokenCount", `Int n) ]
          | None -> []) );
      ("responseId", `String "standin-1");
    ]

let output_text text =
  `Assoc [ ("type", `String "output_text"); ("text", `String text) ]

let message ?phase parts =
  `Assoc
    ([ ("type", `String "message"); ("role", `String "assistant") ]
    @ (match phase with
      | Some phase -> [ ("phase", `String phase) ]
      | None -> [])
    @ [ ("content", `List parts) ])

let openai_says ?(status = "completed") ?incomplete ?error output =
  `Assoc
    ([ ("status", `String status); ("output", `List output) ]
    @ (match incomplete with
      | Some reason ->
          [ ("incomplete_details", `Assoc [ ("reason", `String reason) ]) ]
      | None -> [ ("incomplete_details", `Null) ])
    @ [
        ( "error",
          match error with
          | Some (code, message) ->
              `Assoc [ ("code", `String code); ("message", `String message) ]
          | None -> `Null );
        ( "usage",
          `Assoc [ ("input_tokens", `Int 12); ("output_tokens", `Int 9) ] );
      ])

let choice ?(index = 0) ?(reason = `String "stop") members =
  `Assoc
    [
      ("index", `Int index);
      ("finish_reason", reason);
      ("message", `Assoc (("role", `String "assistant") :: members));
    ]

let content text = ("content", `String text)

let together_says choices =
  `Assoc
    [
      ("id", `String "standin-1");
      ("choices", `List choices);
      ( "usage",
        `Assoc [ ("prompt_tokens", `Int 12); ("completion_tokens", `Int 9) ] );
    ]

let read ?text ?elements ?stop_reason ?output_tokens ?failure ?structured
    ~logged name model answer why =
  answered ?text ?elements ?stop_reason ?output_tokens ?failure ?structured
    ~input_tokens:12 ~logged name model answer why

let explained text = why_withheld "explanation" [ ("explanation", text) ]
let empty stop_reason = unreadable ~stop_reason (detail "empty" [])

let several n stop_reason =
  unreadable ~stop_reason (detail "several" [ ("count", string_of_int n) ])

(* What a driver makes of an answer it has none of, [model]'s of [provider]. *)
let of_no_answer provider model =
  let named case = inference_provider_value provider ^ case in
  let refused status message =
    failed ~raises:"ProviderStatusError" ~status "refused"
      [
        ("called", called provider);
        ("status", string_of_int status);
        ("message", message);
      ]
  in
  [
    had (named "-refuses") model ~status:400
      ~answer:
        (`Assoc
           [
             ("error", `Assoc [ ("message", `String "the prompt is too long") ]);
           ])
      ~failure:(refused 400 "the prompt is too long")
      ~logged:[ "generation-refused" ]
      "a refusal's error says its status and the words of its body's \
       error.message";
    had
      (named "-refuses-in-no-json")
      model ~status:404 ~answer_text:"no such page"
      ~failure:(refused 404 "no such page")
      ~logged:[ "generation-refused" ]
      "or its body as it was sent, where that is not such JSON";
    had (named "-never-answers") model
      ~failure:
        (failed "generation-unanswered"
           [ ("model", model); ("called", called provider) ])
      ~logged:[ "generation-unanswered" ]
      "a connection that ends unanswered on every asking has no answer, and no \
       status";
    had (named "-answers-no-json") model ~status:200 ~answer_text:"<html>"
      ~failure:(unreadable ~stop_reason:"unknown" (detail "not-an-object" []))
      ~logged:[ "not-an-object" ] "an answer that is no JSON is no JSON object";
  ]

(* A refusal of Google's that says to wait [delay]. *)
let google_waits delay =
  [
    ( "error",
      `Assoc
        [
          ("code", `Int 429);
          ("message", `String "the quota is spent");
          ("status", `String "RESOURCE_EXHAUSTED");
          ( "details",
            `List
              [
                `Assoc
                  [
                    ("@type", `String "type.googleapis.com/google.rpc.ErrorInfo");
                    ("reason", `String "RATE_LIMIT_EXCEEDED");
                  ];
                `Assoc
                  [
                    ("@type", `String "type.googleapis.com/google.rpc.RetryInfo");
                    ("retryDelay", `String delay);
                  ];
              ] );
        ] );
  ]

let answers =
  [
    read "google-text" "gemini-by-level" ~output_tokens:12 ~text:words
      ~stop_reason:"end_turn" ~logged:[ "answered" ]
      (google_says ~thoughts:7
         [
           candidate ~reason:"STOP"
             [
               thought "Babbage, then."; part "The Analytical "; part "Engine.";
             ];
         ])
      "the text is the candidate's parts but the model's thoughts, joined, and \
       the thoughts are counted among the tokens written";
    had "google-refuses-for-long" "gemini-by-level" ~status:429
      ~answer:(`Assoc (google_waits "3600s"))
      ~failure:
        (failed ~raises:"ProviderStatusError" ~status:429 "wait-stated"
           [
             ( "failure",
               (failed "refused"
                  [
                    ("called", called Google);
                    ("status", "429");
                    ("message", "the quota is spent");
                  ])
                 .says );
             ("said", wait "delay" [ ("delay", "3600s") ]);
           ])
      ~logged:[ "generation-refused" ]
      "a wait too long to be waited is said as the refusal's body stated it";
    read "google-cut-off" "gemini-by-level" ~output_tokens:5 ~text:words
      ~stop_reason:"max_tokens" ~logged:[ "answered" ]
      (google_says [ candidate ~reason:"MAX_TOKENS" [ part words ] ])
      "MAX_TOKENS is an answer cut off";
    read "google-other-reason" "gemini-by-level" ~output_tokens:5 ~text:words
      ~stop_reason:"OTHER" ~logged:[ "answered" ]
      (google_says [ candidate ~reason:"OTHER" [ part words ] ])
      "any other reason that withholds nothing is the provider's own word";
    read "google-no-reason" "gemini-by-level" ~output_tokens:5 ~text:words
      ~stop_reason:"unknown" ~logged:[ "answered" ]
      (google_says [ candidate [ part words ] ])
      "a reason the provider does not state is unknown";
    read "google-prompt-blocked" "gemini-by-level" ~output_tokens:5
      ~failure:(withheld "SAFETY" ~why:(why_withheld "prompt-blocked" []))
      ~logged:[ "withheld" ]
      (match google_says [] with
      | `Assoc members ->
          `Assoc
            (("promptFeedback", `Assoc [ ("blockReason", `String "SAFETY") ])
            :: members)
      | other -> other)
      "a prompt the provider blocked is an answer withheld, and the error says \
       it was the prompt";
    answered "google-no-tokens" "gemini-by-level" ~text:words
      ~stop_reason:"end_turn" ~logged:[ "answered" ]
      (`Assoc
         [ ("candidates", `List [ candidate ~reason:"STOP" [ part words ] ]) ])
      "where the provider counts no tokens, none are counted";
    read "google-tokens-of-thought-alone" "gemini-by-level" ~output_tokens:7
      ~failure:(empty "max_tokens") ~logged:[ "google-empty" ]
      (`Assoc
         [
           ("candidates", `List [ candidate ~reason:"MAX_TOKENS" [] ]);
           ( "usageMetadata",
             `Assoc
               [ ("promptTokenCount", `Int 12); ("thoughtsTokenCount", `Int 7) ]
           );
         ])
      "Google leaves out a count of nothing, so the thoughts' alone is the \
       whole of what was written";
    read "google-two-candidates" "gemini-by-level" ~output_tokens:5
      ~failure:(several 2 "end_turn") ~logged:[ "several" ]
      (google_says
         [
           candidate ~reason:"STOP" [ part words ];
           candidate ~reason:"STOP" [ part "The Difference Engine." ];
         ])
      "one answer was asked for, and none of two is chosen";
    read "google-thoughts-alone" "gemini-by-level" ~output_tokens:12
      ~failure:(empty "max_tokens") ~logged:[ "google-empty" ]
      (google_says ~thoughts:7
         [ candidate ~reason:"MAX_TOKENS" [ thought "Babbage, then." ] ])
      "a model that thought until it was cut off answered nothing, and the \
       failure says it was cut off";
    answered "google-no-object" "gemini-by-level"
      ~failure:(unreadable ~stop_reason:"unknown" (detail "not-an-object" []))
      ~logged:[ "not-an-object" ] (`List [])
      "a body that is no JSON object states no text and no reason";
    read "google-array" "gemini-by-level" ~output_tokens:5 ~structured:true
      ~elements:[ highlight ] ~stop_reason:"end_turn"
      ~logged:[ "answered-structured" ]
      (google_says [ candidate ~reason:"STOP" [ part array ] ])
      "the text is the array, as the model wrote it";
    read "google-not-json" "gemini-by-level" ~output_tokens:5 ~structured:true
      ~failure:(unreadable ~stop_reason:"end_turn" (detail "not-json" []))
      ~logged:[ "unreadable" ]
      (google_says [ candidate ~reason:"STOP" [ part words ] ])
      "a text that is not JSON is no array";
  ]
  @ List.map
      (fun reason ->
        read
          ("google-withheld-"
          ^ String.map
              (function '_' -> '-' | c -> c)
              (String.lowercase_ascii reason))
          "gemini-by-level" ~output_tokens:5
          ~failure:(withheld reason ~why:(explained "It was stopped."))
          ~logged:[ "withheld" ]
          (google_says
             [ candidate ~reason ~message:"It was stopped." [ part words ] ])
          "a candidate the provider stopped for this is withheld, whatever it \
           carried, and its finishMessage says why")
      [
        "SAFETY";
        "RECITATION";
        "LANGUAGE";
        "BLOCKLIST";
        "PROHIBITED_CONTENT";
        "SPII";
        "ESCALATION";
        "PUP_LIMITED_DISABLED";
      ]
  @ [
      read "openai-text" "gpt-by-effort" ~output_tokens:9 ~text:words
        ~stop_reason:"end_turn" ~logged:[ "answered" ]
        (openai_says
           [
             `Assoc [ ("type", `String "reasoning"); ("summary", `List []) ];
             message ~phase:"commentary" [ output_text "Let me see." ];
             message ~phase:"final_answer" [ output_text words ];
           ])
        "the text is the final answer's, and neither the reasoning nor the \
         commentary before it";
      read "openai-text-of-no-phase" "gpt-by-effort" ~output_tokens:9
        ~text:words ~stop_reason:"end_turn" ~logged:[ "answered" ]
        (openai_says [ message [ output_text words ] ])
        "a message that states no phase is the final one";
      read "openai-cut-off" "gpt-by-effort" ~output_tokens:9 ~text:words
        ~stop_reason:"max_tokens" ~logged:[ "answered" ]
        (openai_says ~status:"incomplete" ~incomplete:"max_output_tokens"
           [ message [ output_text words ] ])
        "incomplete for max_output_tokens is an answer cut off";
      read "openai-incomplete-otherwise" "gpt-by-effort" ~output_tokens:9
        ~text:words ~stop_reason:"max_messages" ~logged:[ "answered" ]
        (openai_says ~status:"incomplete" ~incomplete:"max_messages"
           [ message [ output_text words ] ])
        "incomplete for another reason that withholds nothing is the \
         provider's own word";
      read "openai-incomplete-unsaid" "gpt-by-effort" ~output_tokens:9
        ~text:words ~stop_reason:"incomplete" ~logged:[ "answered" ]
        (openai_says ~status:"incomplete" [ message [ output_text words ] ])
        "incomplete with no reason stated is its status";
      read "openai-filtered" "gpt-by-effort" ~output_tokens:9
        ~failure:(withheld "content_filter")
        ~logged:[ "withheld" ]
        (openai_says ~status:"incomplete" ~incomplete:"content_filter"
           [ message [ output_text words ] ])
        "an answer a filter ended is withheld, whatever it carried";
      read "openai-refusal" "gpt-by-effort" ~output_tokens:9
        ~failure:
          (withheld "refusal" ~why:(explained "I cannot help with that."))
        ~logged:[ "withheld" ]
        (openai_says
           [
             message
               [
                 `Assoc
                   [
                     ("type", `String "refusal");
                     ("refusal", `String "I cannot help with that.");
                   ];
               ];
           ])
        "a refusal in the place of the text is withheld, in the model's words";
    ]
  @ List.map
      (fun code ->
        read
          ("openai-withheld-" ^ String.map (function '_' -> '-' | c -> c) code)
          "gpt-by-effort" ~output_tokens:9
          ~failure:(withheld code ~why:(explained "The request was blocked."))
          ~logged:[ "withheld" ]
          (openai_says ~status:"failed"
             ~error:(code, "The request was blocked.")
             [])
          "a generation that failed for what was asked is withheld")
      [
        "invalid_prompt";
        "bio_policy";
        "misalignment_policy_violation";
        "image_content_policy_violation";
      ]
  @ [
      read "openai-failed" "gpt-by-effort" ~output_tokens:9
        ~failure:
          (failed "generation-failed"
             [
               ("called", called Openai);
               ("code", "server_error");
               ("why", explained "The model broke.");
             ])
        ~logged:[ "generation-failed" ]
        (openai_says ~status:"failed"
           ~error:("server_error", "The model broke.")
           [])
        "a generation that failed for any other reason has no class, and is \
         not asked again";
      read "openai-failed-unsaid" "gpt-by-effort" ~output_tokens:9
        ~failure:
          (failed "generation-failed"
             [ ("called", called Openai); ("code", "unknown"); ("why", "") ])
        ~logged:[ "generation-failed" ]
        (openai_says ~status:"failed" [])
        "a code the provider does not state is unknown";
      read "openai-two-texts" "gpt-by-effort" ~output_tokens:9
        ~failure:(several 2 "end_turn") ~logged:[ "several" ]
        (openai_says
           [
             message [ output_text words ];
             message [ output_text "The Difference Engine." ];
           ])
        "one answer was asked for, and none of two is chosen";
      read "openai-reasoning-alone" "gpt-by-effort" ~output_tokens:9
        ~failure:(empty "max_tokens") ~logged:[ "openai-empty" ]
        (openai_says ~status:"incomplete" ~incomplete:"max_output_tokens"
           [ `Assoc [ ("type", `String "reasoning"); ("summary", `List []) ] ])
        "a model that reasoned until it was cut off answered nothing";
      answered "openai-no-object" "gpt-by-effort"
        ~failure:(unreadable ~stop_reason:"unknown" (detail "not-an-object" []))
        ~logged:[ "not-an-object" ] (`String words)
        "a body that is no JSON object states no text and no reason";
      read "openai-array" "gpt-by-effort" ~output_tokens:9 ~structured:true
        ~elements:[ highlight @ [ ("suffix", `String " in 1843") ] ]
        ~stop_reason:"end_turn" ~logged:[ "answered-structured" ]
        (openai_says
           [
             message
               [
                 output_text
                   (Yojson.Safe.to_string
                      (`Assoc
                         [
                           ( "elements",
                             `List
                               [
                                 `Assoc
                                   (highlight
                                   @ [
                                       ("prefix", `Null);
                                       ("suffix", `String " in 1843");
                                     ]);
                               ] );
                         ]));
               ];
           ])
        "the array is the object's elements, and a null in the place of a \
         property that may be left out is that property left out";
      read "openai-array-at-the-root" "gpt-by-effort" ~output_tokens:9
        ~structured:true
        ~failure:(unreadable ~stop_reason:"end_turn" (detail "no-elements" []))
        ~logged:[ "unreadable" ]
        (openai_says [ message [ output_text array ] ])
        "JSON that is not the object asked for is not read, though it is an \
         array";
      read "openai-not-json" "gpt-by-effort" ~output_tokens:9 ~structured:true
        ~failure:(unreadable ~stop_reason:"end_turn" (detail "not-json" []))
        ~logged:[ "unreadable" ]
        (openai_says [ message [ output_text words ] ])
        "a text that is not JSON is no array";
      read "together-text" "standin/by-effort" ~output_tokens:9 ~text:words
        ~stop_reason:"end_turn" ~logged:[ "answered" ]
        (together_says
           [ choice [ content words; ("reasoning", `String "Babbage, then.") ] ])
        "the text is the choice's content, and not the reasoning beside it";
      read "together-end-of-sequence" "standin/by-effort" ~output_tokens:9
        ~text:words ~stop_reason:"end_turn" ~logged:[ "answered" ]
        (together_says [ choice ~reason:(`String "eos") [ content words ] ])
        "eos is a model that finished, as stop is";
      read "together-cut-off" "standin/by-effort" ~output_tokens:9 ~text:words
        ~stop_reason:"max_tokens" ~logged:[ "answered" ]
        (together_says [ choice ~reason:(`String "length") [ content words ] ])
        "length is an answer cut off";
      read "together-other-reason" "standin/by-effort" ~output_tokens:9
        ~text:words ~stop_reason:"tool_calls" ~logged:[ "answered" ]
        (together_says
           [ choice ~reason:(`String "tool_calls") [ content words ] ])
        "any other reason is the provider's own word";
      read "together-no-reason" "standin/by-effort" ~output_tokens:9 ~text:words
        ~stop_reason:"unknown" ~logged:[ "answered" ]
        (together_says [ choice ~reason:`Null [ content words ] ])
        "a reason the provider does not state is unknown";
      read "together-thinking-all-the-same" "standin/by-toggle" ~output_tokens:9
        ~text:words ~stop_reason:"end_turn"
        ~logged:[ "together-thinking"; "answered" ]
        (together_says
           [
             choice
               [
                 content words; ("reasoning_content", `String "Babbage, then.");
               ];
           ])
        "a model asked not to think that did is answered all the same, and \
         that is logged";
      read "together-reasoning-alone" "standin/by-effort" ~output_tokens:9
        ~failure:(empty "max_tokens") ~logged:[ "together-empty" ]
        (together_says
           [
             choice ~reason:(`String "length")
               [ ("content", `Null); ("reasoning", `String "Babbage, then.") ];
           ])
        "a model that reasoned until it was cut off answered nothing";
      read "together-two-choices" "standin/by-effort" ~output_tokens:9
        ~failure:(several 2 "end_turn") ~logged:[ "several" ]
        (together_says
           [
             choice [ content words ];
             choice ~index:1 [ content "The Difference Engine." ];
           ])
        "one answer was asked for, and none of two is chosen";
      answered "together-no-object" "standin/by-effort"
        ~failure:(unreadable ~stop_reason:"unknown" (detail "not-an-object" []))
        ~logged:[ "not-an-object" ] `Null
        "a body that is no JSON object states no text and no reason";
      read "together-array" "standin/by-toggle" ~output_tokens:9
        ~structured:true ~elements:[ highlight ] ~stop_reason:"end_turn"
        ~logged:[ "answered-structured" ]
        (together_says [ choice [ content array ] ])
        "the text is the array, as the model wrote it";
      read "together-not-an-array" "standin/by-toggle" ~output_tokens:9
        ~structured:true
        ~failure:
          (unreadable ~stop_reason:"end_turn"
             (detail "not-array" [ ("kind", "object") ]))
        ~logged:[ "unreadable" ]
        (together_says
           [ choice [ content (Yojson.Safe.to_string (`Assoc highlight)) ] ])
        "JSON that is no array is not read as one";
    ]
  @ of_no_answer Google "gemini-by-level"
  @ of_no_answer Openai "gpt-by-effort"
  @ of_no_answer Together "standin/by-effort"

(* ── Askings ─────────────────────────────────────────────────────────── *)

let ended : item_answers_item =
  { status = None; headers = None; date_in = None; body = None }

let status ?headers ?date_in ?body status : item_answers_item =
  { status = Some status; headers; date_in; body }

let asking ?provider ?fails ?most ~waits name answers why : askings_item =
  {
    why;
    name;
    provider;
    answers;
    least_waits_ms = waits;
    most_waits_ms = most;
    fails;
  }

let askings =
  List.map
    (fun refusal ->
      asking
        ("refused-" ^ string_of_int refusal)
        ~fails:"refused" ~waits:[ 375; 750 ]
        [ status refusal; status refusal; status refusal ]
        "a status that says to try again is, twice and no more")
    [ 408; 409; 429; 500; 501; 503; 529 ]
  @ List.map
      (fun refusal ->
        asking
          ("refused-for-good-" ^ string_of_int refusal)
          ~fails:"refused" ~waits:[]
          [ status refusal ]
          "any other status is not asked again")
      [ 400; 401; 403; 404; 422 ]
  @ [
      asking "never-answered" ~fails:"generation-unanswered" ~waits:[ 375; 750 ]
        [ ended; ended; ended ]
        "a connection that ends unanswered is asked again as a refusal is";
      asking "answered-second" ~waits:[ 375 ]
        [ status 503; status 200 ]
        "a request answered on a later asking is answered";
      asking "answered-third" ~waits:[ 375; 750 ]
        [ ended; status 429; status 200 ]
        "the askings are counted together, whatever each failed for";
      asking "refused-for-good-and-told-to-ask" ~fails:"refused" ~waits:[]
        [ status 400 ~headers:[ ("x-should-retry", "true") ] ]
        "the status says whether to ask again, and no other header does";
      asking "refused-and-told-not-to-ask" ~fails:"refused" ~waits:[ 375; 750 ]
        (List.init 3 (fun _ ->
             status 503 ~headers:[ ("x-should-retry", "false") ]))
        "and neither does one that says not to";
      asking "wait-in-seconds" ~waits:[ 2000 ] ~most:[ 2250 ]
        [ status 429 ~headers:[ ("retry-after", "2") ]; status 200 ]
        "a wait the refusal states is waited";
      asking "wait-in-milliseconds" ~waits:[ 1500 ] ~most:[ 1750 ]
        [
          status 429
            ~headers:[ ("retry-after-ms", "1500"); ("retry-after", "60") ];
          status 200;
        ]
        "a wait stated in milliseconds is the one waited, where both are";
      asking "longest-wait" ~waits:[ 120000 ] ~most:[ 120250 ]
        [ status 503 ~headers:[ ("retry-after", "120") ]; status 200 ]
        "two minutes is waited";
      asking "longer-than-the-longest" ~fails:"wait-stated" ~waits:[]
        [ status 429 ~headers:[ ("retry-after", "121") ] ]
        "longer than two minutes is not, and the request is not asked again";
      asking "no-wait" ~waits:[ 0 ] ~most:[ 250 ]
        [ status 429 ~headers:[ ("retry-after", "0") ]; status 200 ]
        "a wait of none is a wait stated, and shorter than the least of one \
         that states none";
      asking "wait-until-a-date" ~waits:[ 2500 ] ~most:[ 4250 ]
        [
          status 503 ~headers:[ ("retry-after", "{date}") ] ~date_in:4;
          status 200;
        ]
        "a date is waited for";
      asking "wait-until-a-date-gone-by" ~waits:[ 0 ] ~most:[ 250 ]
        [
          status 503 ~headers:[ ("retry-after", "{date}") ] ~date_in:(-60);
          status 200;
        ]
        "one gone by is a wait of none";
      asking "wait-until-too-late-a-date" ~fails:"wait-stated" ~waits:[]
        [ status 429 ~headers:[ ("retry-after", "{date}") ] ~date_in:130 ]
        "and one more than two minutes off is not waited for";
      asking "google-wait-in-its-body" ~provider:Google ~waits:[ 1500 ]
        ~most:[ 1750 ]
        [ status 429 ~body:(google_waits "1.5s"); status 200 ]
        "Google says how long in its refusal's body, and that is waited";
      asking "google-wait-in-a-header-too" ~provider:Google ~waits:[ 2000 ]
        ~most:[ 2250 ]
        [
          status 429
            ~headers:[ ("retry-after", "2") ]
            ~body:(google_waits "60s");
          status 200;
        ]
        "a header is heard before the body";
      asking "google-longest-wait" ~provider:Google ~waits:[ 120000 ]
        ~most:[ 120250 ]
        [ status 503 ~body:(google_waits "120s"); status 200 ]
        "two minutes said there is waited";
      asking "google-longer-than-the-longest" ~provider:Google
        ~fails:"wait-stated" ~waits:[]
        [ status 429 ~body:(google_waits "120.5s") ]
        "and longer is not";
      asking "openai-wait-in-its-body" ~provider:Openai ~waits:[ 375 ]
        ~most:[ 59999 ]
        [ status 429 ~body:(google_waits "60s"); status 200 ]
        "no other provider's body is heard";
    ]

(* ── How a generation is counted ─────────────────────────────────────── *)

let counted =
  let hosted = [ Anthropic; Google; Openai; Together ] in
  let every = Ollama :: hosted in
  let told = [ Google; Openai; Together ] in
  let count ?(outcome = Some "error") ?fails ?detail ~structured name providers
      why : counted_item =
    { why; name; providers; structured; fails; detail; outcome }
  in
  let unread detail providers why =
    count ~fails:"unreadable" ~detail ~structured:true ("array-" ^ detail)
      providers why
  in
  [
    count "text-read" every ~structured:false ~outcome:(Some "success")
      "a text read is a success, cut off or not";
    count "array-read" every ~structured:true ~outcome:(Some "success")
      "an array read is one too";
    count "text-empty" every ~structured:false ~fails:"unreadable"
      ~detail:"empty" "an answer with nothing in it is an error";
    count "text-not-an-object" every ~structured:false ~fails:"unreadable"
      ~detail:"not-an-object" "so is one whose body is no JSON object";
    count "text-several" told ~structured:false ~fails:"unreadable"
      ~detail:"several" "and one that holds more than the one asked for";
    unread "empty" every "an array asked for and not had is an error";
    unread "not-an-object" every "whatever the body is";
    unread "not-json" every
      "a text that is not JSON is an error on every provider: whoever asked \
       has a failure, though the provider answered";
    unread "not-array"
      [ Anthropic; Google; Ollama; Together ]
      "and so is JSON that is no array";
    unread "no-elements" [ Openai ]
      "or that is not the object OpenAI was asked for";
    unread "several" told "more than one answer is none";
    count "withheld"
      [ Anthropic; Google; Openai ]
      ~structured:false ~fails:"withheld" "an answer withheld is an error";
    count "failed" [ Openai ] ~structured:false ~fails:"generation-failed"
      "a generation the provider says failed is one";
    count "refused" every ~structured:false ~fails:"refused"
      "a generation refused is one, counted once however often it was asked";
    count "refused-for-long" hosted ~structured:false ~fails:"wait-stated"
      "and one whose refusal says to wait too long";
    count "unanswered" every ~structured:false ~fails:"generation-unanswered"
      "a generation left unanswered is one, counted once however often it was \
       asked";
    count "not-asked-of-anthropic" [ Anthropic ] ~structured:true
      ~fails:"no-structured-outputs" ~outcome:None
      "a model not known to hold a reply to a schema is asked nothing, and \
       nothing is counted";
    count "not-asked" told ~structured:true
      ~fails:"catalogue-no-structured-outputs" ~outcome:None "nor of these";
  ]

let v =
  Author.table "inference" "driver-cases" ~stamp
    {
      comment =
        "What the driver of a provider the model catalogue tells of asks its \
         provider, what it makes of each answer, and when it asks again \
         (WORKER-SERVICE.md M6 to M8, D22 to D25, F10 to F15, K8), as every \
         implementation's driver must do it. An implementation's own tests run \
         every case, against a server they play, and fail on a difference, and \
         on a section, a provider or a case they do not know or do not run, in \
         whatever language it is written: no conformance suite plays these \
         providers, because what a driver is told of a model is read from a \
         catalogue whose form is the implementation's. Add a case here before \
         changing an implementation. `providers` is what is so of every \
         request of a provider. A request carries its key in `keyHeader`, \
         `content-type: application/json` where it has a body, and besides \
         them only what HTTP itself needs, though it may name what sends it, \
         as `user-agent`. `models` is what the catalogue says of each model \
         the cases ask, in this table's own words: a test hands its driver the \
         same facts in its catalogue's form. `unmade` is each model no client \
         can be made for. `limits` is what learning a model's limits asks, \
         each request by its method and its path from the engine's `baseUrl`, \
         the answer it is given, and the limits learned of it or the failure. \
         `requests` is the one request a generation posts, its `path` from the \
         engine's `baseUrl` and its `body`, whose members may come in any \
         order, or the failure where nothing is asked. `elements` names what \
         an array is asked of, a row of \
         definitions/tables/worker/answer_formats.ml or \
         definitions/tables/librarian/answer_formats.ml. `answers` is what is \
         made of an answer, every asking of the one generation given the same: \
         the `text` or the `elements` read, why the model stopped, the tokens \
         counted, or the failure, and what is logged of it. The tokens of an \
         answer that fails are counted too. `askings` is when a request is \
         asked again, and is so of every provider but Ollama, or of the one \
         `provider` a case names, and of a request that learns limits as of a \
         generation: `answers` is what becomes of each asking, and \
         `leastWaitsMs` the least the driver waits before each one after the \
         first. `mostWaitsMs` is the most, where a driver that hears the wrong \
         wait, or none, would wait another time. A test that moves a clock \
         need not wait them. `counted` is the `inference.outcome` \
         (definitions/tables/service_telemetry/telemetry.ml) a generation is \
         counted with (WORKER-SERVICE.md T3), by what came of it, on each of \
         the `providers` it names, Ollama and Anthropic among them. A \
         `failure`'s `says` is the whole of its words, the words of `row` \
         filled.";
      providers =
        [
          ( Google,
            {
              key_header = "x-goog-api-key";
              key_value = "{key}";
              at_once = 4;
              checks_yield = true;
              connect_seconds = 10;
              limits_seconds = Some 60;
            } );
          ( Openai,
            {
              key_header = "authorization";
              key_value = "Bearer {key}";
              at_once = 4;
              checks_yield = true;
              connect_seconds = 10;
              limits_seconds = None;
            } );
          ( Together,
            {
              key_header = "authorization";
              key_value = "Bearer {key}";
              at_once = 4;
              checks_yield = true;
              connect_seconds = 10;
              limits_seconds = Some 60;
            } );
        ];
      models;
      unmade =
        List.map
          (fun (name, model, effort) ->
            {
              why =
                "Google's API has no level for this effort, and it is the \
                 least the catalogue names, so there is no least thinking to \
                 ask for";
              name;
              model;
              failure =
                {
                  row = "effort-unsendable";
                  says =
                    filled
                      (row "factory refusal" "effort-unsendable"
                         messages.factory
                         (fun (r : Tables.Worker_messages.factory_item) ->
                           r.name))
                        .refused
                      [
                        ("effort", effort);
                        ("model", model);
                        ("called", called Google);
                      ];
                  raises = None;
                  status = None;
                  stop_reason = None;
                };
            })
          [
            ("google-no-such-level", "gemini-by-no-level", "max");
            ("google-no-level-of-none", "gemini-from-none", "none");
          ];
      limits;
      requests;
      answers;
      askings;
      counted;
    }
