open Xynolog_protocol_schema

let count description =
  Author.schema ~description ~type_:[ Integer ] ~minimum:1.
    ~maximum:9007199254740991. ()

let closed ?description properties required =
  Author.schema ?description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let name description =
  Author.schema ~description ~type_:[ String ] ~pattern:"^[a-z]+(-[a-z]+)*$" ()

(* What a word is said of: a variable for each thing it takes. *)
let of_variables =
  ( "of",
    Author.schema ~description:"Its variables, in order." ~type_:[ Array ]
      ~items:(Author.schema ~type_:[ String ] ~pattern:"^[a-z]$" ())
      ~min_items:1 () )

let word =
  ( "word",
    name
      "A fact of definitions/tables/steward/words.ml, or a word that is \
       defined." )

let definition =
  closed
    ~description:
      "One word that is no fact, and the ways for it to be so. It is made of \
       facts, and of the words that are defined before it."
    [
      ("word", name "What it is called. No fact and no other word is called so.");
      of_variables;
      ( "ways",
        Author.schema
          ~description:
            "It is so where all of `where` is so in one of these, of whatever \
             its variables stand for, and nowhere else."
          ~type_:[ Array ]
          ~items:
            (closed
               [
                 ("name", name "What this way is called.");
                 ( "where",
                   Author.schema
                     ~description:
                       "All of these are so. Each is of variables that the \
                        word is of."
                     ~ref_:
                       (Author.local "/properties/rules/items/properties/where")
                     () );
               ]
               [ "name"; "where" ])
          ~min_items:1 () );
    ]
    [ "word"; "of"; "ways" ]

let v =
  Author.table_schema "steward" "rules"
    (closed
       ~description:
         "definitions/tables/steward/rules.ml: the rules by which the Steward \
          asks for jobs, and what the words of them say."
       [
         ( "$comment",
           Author.schema
             ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
             () );
         ( "definitions",
           Author.schema
             ~description:
               "The words that the rules use and that are no facts, each after \
                those it is made of."
             ~type_:[ Array ] ~items:definition () );
         ( "rules",
           Author.schema ~type_:[ Array ]
             ~items:
               (closed
                  ~description:
                    "One rule: for each way to give its variables values that \
                     makes all of `where` so, `holds` must be so. Where it is \
                     not, the Steward asks for `make`."
                  [
                    ( "name",
                      name
                        "The rule's name, which each job it asks for carries \
                         as its `rule`." );
                    ( "where",
                      Author.schema
                        ~description:
                          "Which cases it is about: all of these are so. Their \
                           order says nothing."
                        ~type_:[ Array ]
                        ~items:
                          (closed
                             [
                               ( "not",
                                 Author.schema
                                   ~description:
                                     "Stated where the word must not be so."
                                   ~type_:[ Boolean ]
                                   ~enum:[ Bool_literal true ] () );
                               word;
                               of_variables;
                             ]
                             [ "word"; "of" ])
                        ~min_items:1 () );
                    ( "holds",
                      closed ~description:"What must be so in each case."
                        [ word; of_variables ] [ "word"; "of" ] );
                    ( "make",
                      closed
                        ~description:
                          "The job that makes it so, of the values the \
                           variables have."
                        [
                          ( "jobType",
                            Author.schema ~ref_:(Author.ref Job_type.v) () );
                          Job_yield.beside_job_type;
                          of_variables;
                        ]
                        [ "jobType"; "of" ] );
                    ( "for",
                      closed ~description:"Whom the job is for."
                        [ ("word", Steward_words.person); of_variables ]
                        [ "word"; "of" ] );
                    ( "retry",
                      closed
                        ~description:
                          "When the same thing is asked for again, after a job \
                           for it failed for a passing reason."
                        [
                          ( "count",
                            count
                              "How many of its jobs may fail so. After the \
                               last, the thing is not asked for again." );
                          ("everyMs", count "How long after each such failure.");
                        ]
                        [ "count"; "everyMs" ] );
                  ]
                  [ "name"; "where"; "holds"; "make"; "for"; "retry" ])
             ~min_items:1 () );
         ( "pauseAfterCount",
           count
             "After how many of a rule's jobs in a row have failed for a \
              passing reason, of whatever things, the rule pauses." );
       ]
       [ "$comment"; "definitions"; "rules"; "pauseAfterCount" ])
