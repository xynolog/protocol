open Xynolog_protocol_schema

let count description =
  Author.schema ~description ~type_:[ Integer ] ~minimum:1.
    ~maximum:9007199254740991. ()

let closed ?description properties required =
  Author.schema ?description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

(* What a word is said of: a variable for each thing it takes. *)
let of_variables =
  ( "of",
    Author.schema ~description:"Its variables, in order." ~type_:[ Array ]
      ~items:(Author.schema ~type_:[ String ] ~pattern:"^[a-z]$" ())
      ~min_items:1 () )

let v =
  Author.table_schema "steward" "rules"
    (closed
       ~description:
         "definitions/tables/steward/rules.ml: the rules by which the Steward \
          asks for jobs."
       [
         ( "$comment",
           Author.schema
             ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
             () );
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
                      Author.schema
                        ~description:
                          "The rule's name, which each job it asks for carries \
                           as its `rule`."
                        ~type_:[ String ] ~pattern:"^[a-z]+(-[a-z]+)*$" () );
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
                               ("word", Steward_words.predicate);
                               of_variables;
                             ]
                             [ "word"; "of" ])
                        ~min_items:1 () );
                    ( "holds",
                      closed ~description:"What must be so in each case."
                        [ ("word", Steward_words.predicate); of_variables ]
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
       [ "$comment"; "rules"; "pauseAfterCount" ])
