open Xynolog_protocol_schema

(* What should exist of a thing, which is also what a kind of job may need
   (jobs_needs.ml). *)
let exists =
  Author.schema
    ~description:
      "What of a resource. `text`: the text its annotations are anchored in, \
       which is its own bytes, or an anchored text of its display's present \
       bytes, as its media type's `textSource` says. A decline is one: it says \
       why there are no words."
    ~type_:[ String ] ~enum:[ String_literal "text" ] ()

let count description =
  Author.schema ~description ~type_:[ Integer ] ~minimum:1.
    ~maximum:9007199254740991. ()

let v =
  Author.table_schema "dispatcher" "rules"
    (Author.schema
       ~description:
         "definitions/tables/dispatcher/rules.ml: the rules by which the \
          dispatcher asks for jobs itself."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "rules",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~ref_:(Author.ref Job_rule.v)
                            ~description:
                              "The rule's name, which each job it asks for \
                               carries as its `rule`."
                            () );
                        ( "about",
                          Author.schema
                            ~description:
                              "What it is about. `resource`: each resource \
                               that is not archived."
                            ~type_:[ String ]
                            ~enum:[ String_literal "resource" ]
                            () );
                        ("exists", exists);
                        ( "job",
                          Author.schema
                            ~description:
                              "The kind of job that makes it, where it has to \
                               be made."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "jobType",
                                  Author.schema ~ref_:(Author.ref Job_type.v) ()
                                );
                                Yielded.beside_job_type;
                              ]
                            ~required:[ "jobType" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "failuresCount",
                          count
                            "How many of its jobs for one thing may fail for a \
                             passing reason. After the last, the thing is not \
                             asked for again." );
                        ( "askAgainMs",
                          count
                            "How long after such a failure the thing is asked \
                             for again." );
                        ( "pauseAfterCount",
                          count
                            "After how many such failures in a row, of \
                             whatever things, none of the rule's jobs is \
                             handed to a worker until the next look at \
                             everything." );
                      ]
                    ~required:
                      [
                        "name";
                        "about";
                        "exists";
                        "job";
                        "failuresCount";
                        "askAgainMs";
                        "pauseAfterCount";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "rules" ]
       ~additional_properties:(Boolean_schema false) ())
