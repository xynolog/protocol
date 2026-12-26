open Xynolog_protocol_schema

let job =
  Author.schema
    ~description:
      "A job, by whose it is, for a text of the display's present bytes. \
       `rule-1` is the first the rule asked for, `rule-2` the second, and so \
       on: its id is derived as definitions/tables/jobs/id_cases.ml has it. \
       `person` is one somebody asked for, and `maker` the job the resource's \
       `yield:created` cites. With `earlier-` before it, it is for bytes the \
       display had before: of `maker`, those the resource was made with."
    ~type_:[ String ] ~pattern:"^(earlier-)?(rule-[1-9]|person|maker)$" ()

let instant description =
  Author.schema
    ~description:(description ^ " An ISO 8601 instant.")
    ~type_:[ String ] ()

let closed ?description ?title properties required =
  Author.schema ?description ?title ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let flag = Author.schema ~type_:[ Boolean ] ~enum:[ Bool_literal true ] ()

let came_to =
  Author.schema
    ~ref_:(Author.ref_at Anchored_text_job_done.v "/properties/anchoredText")
    ~description:"What a job that completed said became of the text." ()

(* One of several, each told by the one member it always has. *)
let outcome title ?(beside = []) name value description =
  closed ~title ~description ((name, value) :: beside) [ name ]

let resource =
  closed
    ~description:
      "What the record holds of the resource. Absent where it has none by that \
       id."
    [
      ( "textSource",
        Author.schema
          ~description:
            "The `textSource` of its display's media type in \
             definitions/tables/media_types/registry.ml."
          ~type_:[ String ] () );
      ("archived", Author.schema ~type_:[ Boolean ] ());
      ( "text",
        Author.schema
          ~description:
            "Whether it has an anchored text of its display's present bytes, \
             or a decline in its place."
          ~type_:[ Boolean ] () );
    ]
    [ "textSource"; "archived"; "text" ]

let queued =
  closed ~description:"A job the queue has."
    [
      ("job", job);
      ( "status",
        Author.schema ~type_:[ String ]
          ~enum:
            [
              String_literal "pending";
              String_literal "running";
              String_literal "complete";
              String_literal "failed";
              String_literal "cancelled";
            ]
          () );
      ("completedAt", instant "When it ended. Absent where it has not.");
      ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
      ("anchoredText", came_to);
    ]
    [ "job"; "status" ]

let of_a_job =
  closed ~title:"JobEvent" ~description:"An event that tells of a job."
    [
      ("job", job);
      ( "event",
        Author.schema ~type_:[ String ]
          ~enum:
            [
              String_literal "job:assigned";
              String_literal "job:started";
              String_literal "job:completed";
              String_literal "job:failed";
              String_literal "job:cancelled";
            ]
          () );
      ("at", instant "When it was recorded.");
      ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
      ( "willRetry",
        Author.schema
          ~description:"On a `job:failed`: whether the job was put back."
          ~type_:[ Boolean ] () );
      ("anchoredText", came_to);
    ]
    [ "job"; "event"; "at" ]

let of_the_bytes =
  outcome "Given" "given"
    (instant "When it was recorded.")
    "An event that gives the display its present bytes, a `yield:updated` or \
     an added display with their checksum. The resource's first event is not \
     stated."

let v =
  Author.table_schema "dispatcher" "look-cases"
    (Author.schema
       ~description:
         "definitions/tables/dispatcher/look_cases.ml: what the dispatcher \
          does about a resource's text, and with a mark job on the resource."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ("now", instant "When each look is made.");
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (closed
                    [
                      ( "why",
                        Author.schema
                          ~ref_:
                            (Author.ref_at Case_table.v
                               "/properties/cases/items/properties/why")
                          () );
                      ("resource", resource);
                      ("queue", Author.schema ~type_:[ Array ] ~items:queued ());
                      ( "log",
                        Author.schema
                          ~description:"In the order they were recorded."
                          ~type_:[ Array ]
                          ~items:
                            (Author.schema ~one_of:[ of_a_job; of_the_bytes ] ())
                          () );
                      ( "rule",
                        Author.schema
                          ~description:"What the rule for texts has it do."
                          ~one_of:
                            [
                              outcome "Nothing" "nothing" flag
                                "There is nothing to ask for.";
                              outcome "Waits" "waits" job
                                "That job is open: it looks again when the job \
                                 has ended.";
                              outcome "Asks" "asks" job "It asks for that job.";
                              outcome "Later" "later" job
                                "That job failed for a passing reason, and it \
                                 is too soon to ask again.";
                              outcome "GivesUp" "givesUp" job
                                "It does not ask again for a text of these \
                                 bytes. That job was the last.";
                            ]
                          () );
                      ( "mark",
                        Author.schema
                          ~description:
                            "What becomes of a pending `mark` job on the \
                             resource."
                          ~one_of:
                            [
                              outcome "HandedOut" "handedOut" flag
                                "It goes to a worker that claims it.";
                              outcome "Kept" "kept" flag
                                "It is kept back, and stays `pending`.";
                              outcome "Ended" "ended"
                                (Author.schema
                                   ~description:
                                     "The name of its error in \
                                      definitions/tables/dispatcher/messages.ml."
                                   ~type_:[ String ]
                                   ~pattern:"^[a-z][a-z-]*[a-z]$" ())
                                ~beside:[ ("by", job) ]
                                "The dispatcher ends it, as `failed`.";
                            ]
                          () );
                    ]
                    [ "why"; "queue"; "log"; "rule"; "mark" ])
               () );
         ]
       ~required:[ "now"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
