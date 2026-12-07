open Xynolog_protocol_schema

let v =
  Author.table_schema "embedding" "requests"
    (Author.schema
       ~description:
         "definitions/tables/embedding/requests.ml: how a service asks its \
          embedding provider for the vectors of many texts."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "providers",
             Author.schema
               ~description:
                 "How each kind of provider is asked, by its `type` \
                  (EmbeddingConfig): every kind, and no other."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "textsPerRequest",
                          Author.schema
                            ~description:
                              "How many texts one request carries, at most: a \
                               batch is cut into slices of this many, each one \
                               request, in the order of the texts."
                            ~type_:[ Integer ] ~minimum:1.
                            ~maximum:9007199254740991. () );
                        ( "atOnce",
                          Author.schema
                            ~description:
                              "How many requests are made of the provider at \
                               once, however many resources are being indexed."
                            ~type_:[ Integer ] ~minimum:1.
                            ~maximum:9007199254740991. () );
                      ]
                    ~required:[ "textsPerRequest"; "atOnce" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "requestSeconds",
             Author.schema
               ~description:
                 "How long each request has, counted from when it is sent and \
                  not from when its batch began. Asking a busy provider again \
                  is within it."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "busy",
             Author.schema
               ~description:
                 "A request for the vectors of documents that the provider \
                  answers busy is asked again, after each wait in turn, while \
                  the request's own time allows the wait. A provider busy at \
                  every asking fails the request with that status. A query is \
                  asked once."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "statuses",
                     Author.schema
                       ~description:
                         "The statuses by which a provider says it is busy."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Integer ] ~minimum:4e+02
                            ~maximum:599. ())
                       ~min_items:1 ~unique_items:true () );
                   ( "againAfterSeconds",
                     Author.schema
                       ~description:
                         "The wait before each asking again, in order."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Integer ] ~minimum:1.
                            ~maximum:9007199254740991. ())
                       ~min_items:1 () );
                 ]
               ~required:[ "statuses"; "againAfterSeconds" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "startAgain",
             Author.schema
               ~description:
                 "How many times, at most, a starting service asks again a \
                  provider that answered 404, taken to be still fetching the \
                  model, or could not be reached, taken to be still starting: \
                  within the time the service has to start."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:
         [ "$comment"; "providers"; "requestSeconds"; "busy"; "startAgain" ]
       ~additional_properties:(Boolean_schema false) ())
