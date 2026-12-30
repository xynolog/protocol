open Xynolog_protocol_schema

let one word = Author.schema ~type_:[ String ] ~enum:[ String_literal word ] ()

(* One of the things [what] can be, with [members] beside it. *)
let way ~description word members =
  Author.schema ~description ~type_:[ Object ]
    ~properties:(("what", one word) :: members)
    ~required:("what" :: List.map fst members)
    ~additional_properties:(Boolean_schema false) ()

let operation =
  ( "operation",
    Author.schema
      ~description:
        "Which operation: that of the request the launcher took at this place, \
         counted from 0. A request that is refused isn't counted."
      ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () )

let answer i =
  ( "answer",
    Author.schema
      ~ref_:
        (Author.ref_at Control_request_cases.v
           (Printf.sprintf "/properties/cases/items/properties/answer/oneOf/%d"
              i))
      () )

let does =
  Author.schema
    ~description:
      "What happens: the client sends a line, or closes the launcher's stdin; \
       or an operation says something of itself, gives up its turn, or ends."
    ~one_of:
      [
        way ~description:"The client sends a line." "line"
          [
            ( "line",
              Author.schema ~description:"The line." ~type_:[ String ]
                ~min_length:1 () );
          ];
        way ~description:"The client closes the launcher's stdin." "close" [];
        way ~description:"An operation says something of itself." "tell"
          [ operation ];
        way ~description:"An operation gives up its turn." "give-up-turn"
          [ operation ];
        way ~description:"An operation ends, with its method's result." "finish"
          [ operation ];
      ]
    ()

let seen =
  Author.schema
    ~description:
      "Everything that comes of it, in no order: an operation begins, or the \
       launcher sends a line, or exits."
    ~type_:[ Array ]
    ~items:
      (Author.schema
         ~one_of:
           [
             way ~description:"An operation begins." "begins" [ operation ];
             way
               ~description:
                 "A notifications/progress about the request in flight under \
                  the id."
               "told"
               [ ("id", Author.schema ~ref_:(Author.ref Request_id.v) ()) ];
             way ~description:"An answer that is a result." "result"
               [ answer 0 ];
             way
               ~description:
                 "An answer that is an error: that the request was cancelled, \
                  or refused."
               "error"
               [ answer 1 ];
             way
               ~description:
                 "The launcher exits: it reads no more, and no operation runs."
               "exits" [];
           ]
         ())
    ()

let steps =
  Author.schema ~type_:[ Array ]
    ~items:
      (Author.schema ~type_:[ Object ]
         ~properties:[ ("does", does); ("seen", seen) ]
         ~required:[ "does"; "seen" ]
         ~additional_properties:(Boolean_schema false) ())
    ~min_items:1 ()

let v =
  Author.table_schema "control" "sequence-cases"
    (Author.schema
       ~description:
         "definitions/tables/control/sequence_cases.ml: what a client and the \
          launcher's operations do, a step at a time, and what comes of each \
          step."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ("steps", steps);
                      ]
                    ~required:[ "why"; "steps" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
