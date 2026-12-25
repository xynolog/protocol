open Xynolog_protocol_schema

let v =
  Author.table_schema "retry" "rules"
    (Author.schema
       ~description:
         "definitions/tables/retry/rules.ml: what each of the five retry rules \
          retries, as sets. definitions/tables/retry/cases.ml's rows are \
          examples of them."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "boot",
             Author.schema
               ~description:
                 "A boot pass or a bus request, asked about a response's \
                  status."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "statuses",
                     Author.schema
                       ~description:
                         "The statuses the rule retries, in ascending order."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~ref_:(Author.ref Http_status.v) ())
                       ~min_items:1 ~unique_items:true () );
                 ]
               ~required:[ "statuses" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "job",
             Author.schema
               ~description:
                 "A job's retry budget, asked about a response's status."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "statuses",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/boot/properties/statuses")
                       () );
                   ( "statusFrom",
                     Author.schema ~ref_:(Author.ref Http_status.v)
                       ~description:
                         "Every status at or above this one is retried too. It \
                          is above every status of `statuses`."
                       () );
                 ]
               ~required:[ "statuses"; "statusFrom" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "transport",
             Author.schema
               ~description:
                 "An HTTP client's request, asked about a response's status, \
                  the request's method, and whether it carries an \
                  `Idempotency-Key`. It is retried at one of `statuses` when \
                  it carries a key or its method is one of \
                  `idempotentMethods`, and at no other status."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "statuses",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/boot/properties/statuses")
                       () );
                   ( "idempotentMethods",
                     Author.schema
                       ~description:
                         "The methods a repeat of which cannot cause a second \
                          effect (RFC 9110 § 9.2.2), in capitals. A request's \
                          method is read in any case."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ String ] ~pattern:"^[A-Z]+$" ())
                       ~min_items:1 ~unique_items:true () );
                 ]
               ~required:[ "statuses"; "idempotentMethods" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "refresh",
             Author.schema
               ~description:
                 "Exchanging a refresh token at its issuer, asked about the \
                  issuer's answer."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "statuses",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/boot/properties/statuses")
                       () );
                   ( "statusFrom",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/job/properties/statusFrom")
                       () );
                   ( "noResponse",
                     Author.schema
                       ~description:
                         "Whether the exchange is retried when the issuer gave \
                          no answer at all."
                       ~type_:[ Boolean ] () );
                 ]
               ~required:[ "statuses"; "statusFrom"; "noResponse" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "follow",
             Author.schema
               ~description:
                 "A request its sender sends again itself, asked about the \
                  code it failed with: a job's follower's ask for the job's \
                  status (`job:status-requested`, contract/JOBS.md § Following \
                  a job), and a held job's commit (`mark:commit`, \
                  contract/WORKER-CONTRACT.md § Committing annotations)."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "codes",
                     Author.schema
                       ~description:
                         "The codes such a request is sent again at, in the \
                          order definitions/tables/errors/codes.ml states \
                          them, its vocabularies in order. Any other ends the \
                          follower with that code. A commit is also sent \
                          again, once, after `error` \
                          (contract/WORKER-CONTRACT.md A5)."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:(Author.ref Request_failure_code.v)
                            ())
                       ~min_items:1 ~unique_items:true () );
                 ]
               ~required:[ "codes" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "$comment"; "boot"; "job"; "transport"; "refresh"; "follow" ]
       ~additional_properties:(Boolean_schema false) ())
