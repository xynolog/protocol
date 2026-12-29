open Xynolog_protocol_schema

let closed ?description properties required =
  Author.schema ?description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let list_of ?description ?min_items items =
  Author.schema ?description ~type_:[ Array ] ~items ?min_items ()

let name description =
  Author.schema ~description ~type_:[ String ] ~pattern:"^[a-zA-Z]+$" ()

let words description = Author.schema ~description ~type_:[ String ] ()

let steps description =
  list_of ~description (Author.schema ~ref_:(Author.ref Rule_step.v) ())

let member_values description =
  list_of ~description ~min_items:1
    (Author.schema ~ref_:(Author.ref Rule_member.v) ())

let rule =
  closed
    ~description:
      "What some events change. One that changes nothing has no `steps`."
    [
      ( "events",
        list_of
          ~description:
            "The types of the events it is of, which it treats alike."
          ~min_items:1
          (Author.schema ~type_:[ String ] ()) );
      ( "added",
        closed
          ~description:
            "A thing the event adds, put together before anything is changed."
          [
            ( "from",
              Rule_term.name
                "The member of the payload it is, but for what `with` says. \
                 Absent where `with` says all of it." );
            ( "type",
              name
                "Its type, a schema's name or one of `types`. Stated where \
                 `with` says all of it, and there alone: the payload's schema \
                 says what a member of it is." );
            ( "with",
              member_values "Its members, each absent where its value is." );
          ]
          [ "with" ] );
      ( "needs",
        list_of
          ~description:
            "What must be so of the state it comes to. Absent where the event \
             fits any."
          ~min_items:1
          (Author.schema ~ref_:(Author.ref Rule_need.v) ()) );
      ( "when",
        closed
          ~description:
            "Stated where what becomes of the state depends on the thing \
             added: `steps` where this is so, and `otherwise` where it is not."
          [
            ("member", Rule_term.name "The member of the thing added.");
            ("is", Author.schema ~type_:[ String ] ());
          ]
          [ "member"; "is" ] );
      ("steps", steps "What is changed.");
      ( "otherwise",
        steps "What is changed where `when` is not so. With `when` alone." );
    ]
    [ "events"; "steps" ]

let type_ =
  closed
    ~description:
      "A type of a state, or of a thing in one, which is not one schema's as \
       it stands."
    [
      ("name", name "What it is called, which is no schema's name.");
      ( "is",
        list_of ~description:"The schemas whose members it has." ~min_items:1
          (name "A schema's name.") );
      ( "without",
        list_of ~description:"Members of theirs that it has not." ~min_items:1
          (name "The member.") );
      ( "holds",
        list_of
          ~description:"Lists it has beside those members, or in place of one."
          ~min_items:1
          (closed
             [
               ("member", name "The list.");
               ( "listOf",
                 name "What its things are: a schema's name or one of `types`."
               );
             ]
             [ "member"; "listOf" ]) );
    ]
    [ "name"; "is" ]

let v =
  Author.table_schema "archivist" "event-rules"
    (closed
       ~description:
         "definitions/tables/archivist/event_rules.ml: what each event of the \
          record changes, and so what the record adds up to."
       [
         ( "$comment",
           Author.schema
             ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
             () );
         ( "types",
           list_of ~description:"What each state is, and each thing in one."
             ~min_items:1 type_ );
         ( "functions",
           list_of
             ~description:
               "One for each kind of stream: from a state and an event, the \
                state after it, or none where the event does not fit."
             ~min_items:1
             (closed
                [
                  ("name", name "The function's name.");
                  ( "stream",
                    Author.schema ~ref_:Bus_registry.stream_kind
                      ~description:"The kind of stream whose events it takes."
                      () );
                  ("state", name "The type of its state, one of `types`.");
                  ("variable", name "What the state is called in a rule.");
                  ("log", name "The name of what a whole log adds up to.");
                  ("begins", member_values "The state before the first event.");
                  ( "lists",
                    list_of
                      ~description:
                        "Each list of the state whose things are told apart."
                      (closed
                         [
                           ("list", Rule_term.name "The list.");
                           ( "key",
                             Rule_term.name
                               "The member its things are told apart by. \
                                Absent where each is a text, and is its own \
                                key." );
                           ( "inDictionaryOrder",
                             Author.schema
                               ~description:
                                 "Stated where it is kept in dictionary order \
                                  of the keys. The order of any other is the \
                                  one its things were added in."
                               ~type_:[ Boolean ] ~enum:[ Bool_literal true ] ()
                           );
                         ]
                         [ "list" ]) );
                  ( "every",
                    steps "What every event changes, before its own rule does."
                  );
                  ( "showsText",
                    Author.schema
                      ~description:
                        "Stated where the state after each event is what \
                         `showText` makes of it."
                      ~type_:[ Boolean ] ~enum:[ Bool_literal true ] () );
                  ("rules", list_of ~min_items:1 rule);
                ]
                [
                  "name";
                  "stream";
                  "state";
                  "variable";
                  "log";
                  "begins";
                  "lists";
                  "every";
                  "rules";
                ]) );
         ( "operations",
           list_of
             ~description:
               "What a rule changes of a list, or asks of one, as it is \
                written."
             ~min_items:1
             (closed
                [
                  ("written", words "How it is written.");
                  ("does", words "What it does, or when it is so.");
                ]
                [ "written"; "does" ]) );
         ( "words",
           list_of
             ~description:"What a rule says in one word, and what each means."
             ~min_items:1
             (closed
                [
                  ("written", words "How it is written.");
                  ("means", words "What it is.");
                ]
                [ "written"; "means" ]) );
       ]
       [ "$comment"; "types"; "functions"; "operations"; "words" ])
