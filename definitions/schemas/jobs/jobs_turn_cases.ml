open Xynolog_protocol_schema

let flag description =
  Author.schema ~description ~type_:[ Boolean ] ~enum:[ Bool_literal true ] ()

let job =
  Author.schema ~description:"A job the queue has, by what its turn depends on."
    ~type_:[ Object ]
    ~properties:
      [
        ( "id",
          Author.schema ~description:"Its `metadata.id`." ~type_:[ String ] ()
        );
        ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
        Job_yield.beside_job_type;
        ( "resourceId",
          Author.schema ~ref_:(Author.ref Resource_id.v)
            ~description:"The `resourceId` of its params." () );
        ("status", Job.status);
        ( "created",
          Author.schema
            ~description:"Its `metadata.created`, an ISO 8601 instant."
            ~type_:[ String ] () );
        ("rule", flag "Stated where a rule asked for it.");
        ( "askedOf",
          Author.schema
            ~description:
              "Its `metadata.askedOf`, by whether that is the account that \
               claims. Absent where the job was asked of nobody by name."
            ~type_:[ String ]
            ~enum:[ String_literal "claimant"; String_literal "another" ]
            () );
        ( "byHand",
          flag
            "Stated where it is `running` and has no `worker`: somebody took \
             it by its id." );
        ( "makes",
          Author.schema ~ref_:(Author.ref Resource_id.v)
            ~description:
              "On a job that yields a resource whose `outputMediaType` is one \
               whose text is derived (DerivedTextMediaType): the id that the \
               resource it makes has, which comes from the job's (ARCHIVIST.md \
               § Resources)."
            () );
        ("replaces", flag "Stated where its params state a `replaces`.");
        ("stopAsked", flag "Stated where it has a `cancelRequested`.");
      ]
    ~required:[ "id"; "jobType"; "resourceId"; "status"; "created" ]
    ~additional_properties:(Boolean_schema false) ()

let v =
  Author.table_schema "jobs" "turn-cases"
    (Author.schema
       ~description:
         "definitions/tables/jobs/turn_cases.ml: which pending jobs a claim \
          may be given, and in what order."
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
                        ( "queue",
                          Author.schema
                            ~description:"Every job it has, in no order."
                            ~type_:[ Array ] ~items:job () );
                        ( "turns",
                          Author.schema
                            ~description:
                              "The ids of the pending jobs that may be given \
                               out, the one whose turn it is first."
                            ~type_:[ Array ]
                            ~items:(Author.schema ~type_:[ String ] ())
                            () );
                      ]
                    ~required:[ "why"; "queue"; "turns" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
