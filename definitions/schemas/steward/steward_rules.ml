open Xynolog_protocol_schema

let count description =
  Author.schema ~description ~type_:[ Integer ] ~minimum:1.
    ~maximum:9007199254740991. ()

let closed ?description properties required =
  Author.schema ?description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let where description =
  ( "where",
    Author.schema ~description ~type_:[ Array ]
      ~items:(Author.schema ~ref_:(Author.ref Steward_rule_part.v) ())
      ~min_items:1 () )

let definition =
  closed
    ~description:
      "One word that is no fact, and the ways for it to be so. It is made of \
       facts, and of the words that are defined before it."
    [
      ( "word",
        Steward_rule_part.name
          "What it is called. No fact and no other word is called so." );
      Steward_rule_part.of_variables;
      ( "ways",
        Author.schema
          ~description:
            "It is so where all of `where` is so in one of these, of whatever \
             its variables stand for, and nowhere else."
          ~type_:[ Array ]
          ~items:
            (closed
               [
                 ("name", Steward_rule_part.name "What this way is called.");
                 where
                   "All of these are so. Each is of variables that the word is \
                    of.";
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
                      Steward_rule_part.name
                        "The rule's name, which each job it asks for carries \
                         as its `rule`." );
                    where
                      "Which cases it is about: all of these are so. Their \
                       order says nothing.";
                    ( "holds",
                      closed ~description:"What must be so in each case."
                        [
                          Steward_rule_part.word; Steward_rule_part.of_variables;
                        ]
                        [ "word"; "of" ] );
                    ( "make",
                      closed
                        ~description:
                          "The job that makes it so, of the values the \
                           variables have."
                        [
                          ( "jobType",
                            Author.schema ~ref_:(Author.ref Job_type.v) () );
                          Job_yield.beside_job_type;
                          Steward_rule_part.of_variables;
                        ]
                        [ "jobType"; "of" ] );
                    ( "for",
                      closed ~description:"Whom the job is for."
                        [
                          ("word", Steward_words.person);
                          Steward_rule_part.of_variables;
                        ]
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
