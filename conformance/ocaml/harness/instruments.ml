(* What a sender may say they did a thing with, and what they may not: a
   command says it to a gateway, and an upload's form to an Archivist. The
   harness's own cases hold each of these to the schema an Annotation's
   `instrument` has, so what a suite sends as refused is what the spec
   refuses, for the reason the suite gives. *)

let str text = `String text

(* How [value] is no instrument: each refusal, and empty when it is one. *)
let refusals value =
  match
    Protocol.schema_at
      {
        file = "components/schemas/Annotation.json";
        pointer = "/properties/instrument";
      }
  with
  | Some schema -> Protocol.refusals schema value
  | None ->
      failwith
        "definitions/schemas/components/schemas/annotation.ml gives an \
         annotation no instrument"

(* The names no setting may have, as an Instrument's schema refuses them:
   each a credential's. *)
let refused_names () =
  match
    Protocol.schema_at
      {
        file = "components/schemas/Instrument.json";
        pointer = "/properties/settings";
      }
  with
  | Some (Schema.Schema { all_of = Some refused; _ }) ->
      List.concat_map
        (function
          | Schema.Schema
              { not_ = Some (Schema.Schema { required = Some names; _ }); _ } ->
              names
          | _ ->
              failwith
                "a part of an Instrument's settings refuses something other \
                 than a name")
        refused
  | _ ->
      failwith
        "definitions/schemas/components/schemas/instrument.ml refuses no \
         setting its name"

(* [count] code points, and twice as many bytes. *)
let long count = String.concat "" (List.init count (fun _ -> "é"))

(* As many code points as a text of an Instrument may have, a setting's among
   them, and as the name of a setting may. *)
let longest = long 256
let longest_setting = long 64

(* [count] settings, each of a name of its own. *)
let settings count = List.init count (fun n -> (Printf.sprintf "s%d" n, `Int n))

(* A list that says all an Instrument may, and as much of it: as many things,
   as many settings, and each text as long as it may be. *)
let allowed =
  `List
    (`Assoc
       [
         ("name", str longest);
         ("provider", str longest);
         ("version", str longest);
         ( "settings",
           `Assoc
             ([
                ("temperature", `Float 0.2);
                ("stream", `Bool false);
                ("style", str longest);
                (longest_setting, `Int 4096);
              ]
             @ settings 60) );
       ]
    :: List.init 15 (fun n ->
        `Assoc [ ("name", str (Printf.sprintf "Pen %d" n)) ]))

type refused = {
  why : string;
  said : Yojson.Safe.t;
  setting : string option;
      (** The setting it is refused for, which its refusal names. *)
}

(* What each setting refused below holds, which no refusal repeats. *)
let unrepeated = "never-in-a-refusal"

(* What nobody may say they did a thing with. *)
let refused () =
  let thing members = `List [ `Assoc members ] in
  let model members = thing (("name", str "gemma2:27b") :: members) in
  let set why name value =
    {
      why;
      said =
        model
          [ ("settings", `Assoc [ ("temperature", `Int 0); (name, value) ]) ];
      setting = Some name;
    }
  in
  List.map
    (fun (why, said) -> { why; said; setting = None })
    [
      ("one thing, and no list of them", `Assoc [ ("name", str "gemma2:27b") ]);
      ("an empty list", `List []);
      ("a thing that is only its name", `List [ str "gemma2:27b" ]);
      ("a thing with no name", thing [ ("provider", str "ollama") ]);
      ("a thing whose name is empty", thing [ ("name", str "") ]);
      ( "a thing with a member no Instrument has",
        model [ ("model", str "gemma2:27b") ] );
      ("settings that set nothing", model [ ("settings", `Assoc []) ]);
      ( "seventeen things",
        `List (List.init 17 (fun _ -> `Assoc [ ("name", str "A pencil") ])) );
      ("a thing with too long a name", thing [ ("name", str (longest ^ "é")) ]);
      ( "a thing with too long a provider",
        model [ ("provider", str (longest ^ "é")) ] );
      ( "a thing with too long a version",
        model [ ("version", str (longest ^ "é")) ] );
      ( "a thing with sixty-five settings",
        model [ ("settings", `Assoc (settings 65)) ] );
    ]
  @ [
      set "a setting that holds settings" "sampler"
        (`Assoc [ ("kind", str unrepeated) ]);
      set "a setting that is a list" "stop" (`List [ str unrepeated ]);
      set "a setting with too long a text" "style" (str (unrepeated ^ longest));
      set "a setting with too long a name" (longest_setting ^ "é")
        (str unrepeated);
    ]
  @ List.map
      (fun name -> set ("a setting named " ^ name) name (str unrepeated))
      (refused_names ())

(* Fail unless [text], the refusal of [refused], names the setting it is
   refused for, and repeats none of what the setting held. *)
let holds_refusal what refused text =
  Option.iter
    (fun setting -> Check.contains_text what setting text)
    refused.setting;
  Check.that
    (Printf.sprintf "%s: its refusal repeats the setting: %s" what text)
    (not (Re.execp (Re.compile (Re.str unrepeated)) text))
