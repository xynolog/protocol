open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

(* One request of [channel], which the client sends with [payload], and the
   Archivist's answer on [result]: whether it changed the vocabulary. *)
let asked channel result as_ payload changed =
  [
    Bus_fetch { fetch = channel; payload = Some (`Assoc payload); as_ };
    Backend
      {
        backend = Emit;
        with_ =
          Some
            [
              ("channel", `String result);
              ("correlationId", `Assoc [ ("$var", `String as_) ]);
              ( "payload",
                `Assoc [ ("response", `Assoc [ ("changed", `Bool changed) ]) ]
              );
            ];
        turned_away = None;
      };
  ]

let asked_of_type as_ tag =
  asked "frame:add-entity-type" "frame:entity-type-add-ok" as_
    [ ("tag", `String tag) ]

(* The client is called to [driver] with [with_]; what is then asked is
   answered; and the call returns [value]. *)
let called driver as_ with_ exchanges value =
  Driver
    { driver; with_ = Some with_; returns = None; fails = None; as_ = Some as_ }
  :: List.concat exchanges
  @ [
      Settles
        {
          settles = as_;
          returns = Some (`Assoc [ ("value", value) ]);
          fails = None;
          abandoned = None;
        };
    ]

let schema =
  `Assoc
    [
      ("id", `String "toulmin");
      ("name", `String "Toulmin");
      ("description", `String "The parts of an argument");
      ("domain", `String "general");
      ("tags", `List []);
    ]

let strings items = `List (List.map (fun item -> `String item) items)

let v =
  Author.case Places.Live "vocabulary-added"
    {
      about =
        "adding to the vocabulary gives the caller whether it changed: an \
         entity type or a tag schema that is new gives true, and one that is \
         there gives false; several entity types give those that were new, in \
         the order they were given";
      source =
        "contract/flows/FRAME.md § Operations; \
         definitions/tables/client/surface.ml frame";
      planes = None;
      tier = Some Fleet;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ( "channels",
                      strings
                        [ "frame:add-entity-type"; "frame:add-tag-schema" ] );
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ( "timing",
                      `Assoc
                        [
                          ("busRequestTimeoutMs", `Int 5000);
                          ("invalidationWindowMs", `Int 100);
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("lingerMs", `Int 50);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          State { state = Open };
        ]
        @ called "addEntityType" "newType"
            [ ("type", `String "Person") ]
            [ asked_of_type "t1" "Person" true ]
            (`Bool true)
        @ called "addEntityType" "typeThere"
            [ ("type", `String "Person") ]
            [ asked_of_type "t2" "Person" false ]
            (`Bool false)
        @ called "addEntityTypes" "someNew"
            [ ("types", strings [ "Place"; "Person"; "Event"; "Place" ]) ]
            [
              asked_of_type "t3" "Place" true;
              asked_of_type "t4" "Person" false;
              asked_of_type "t5" "Event" true;
              asked_of_type "t6" "Place" false;
            ]
            (strings [ "Place"; "Event" ])
        @ called "addEntityTypes" "noneNew"
            [ ("types", strings [ "Person" ]) ]
            [ asked_of_type "t7" "Person" false ]
            (strings [])
        @ called "addTagSchema" "newSchema"
            [ ("schema", schema) ]
            [
              asked "frame:add-tag-schema" "frame:tag-schema-add-ok" "s1"
                [ ("schema", schema) ]
                true;
            ]
            (`Bool true)
        @ called "addTagSchema" "schemaThere"
            [ ("schema", schema) ]
            [
              asked "frame:add-tag-schema" "frame:tag-schema-add-ok" "s2"
                [ ("schema", schema) ]
                false;
            ]
            (`Bool false)
        @ [ Quiet { quiet = 300 } ];
    }
