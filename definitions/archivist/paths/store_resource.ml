open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "store-resource"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "storeResource";
            summary = "Store an upload and record the resource";
            description =
              "The gateway's `POST /resources`, forwarded untouched, with the \
               principal the gateway verified. The Archivist stores the bytes \
               at `storageUri` and records the resource — as a clone of the \
               token's source when the upload carries `cloneToken` — \
               attributed to `Xynolog-Principal`. Each `representation` part \
               is stored before the resource is recorded, and recorded after \
               it, by the rules `POST /resources/{id}/representations` adds a \
               file by. One that is refused, or cannot be stored, refuses the \
               upload whole. The Archivist answers once every file is \
               recorded. An upload whose `Idempotency-Key` the Archivist holds \
               for the same principal makes no new resource, and nor does a \
               second upload for one job: with the same fields and bytes of \
               the display it is answered with the resource there is, once \
               each further file it carries that the resource does not hold is \
               added, and with others it is refused 422. One that arrives \
               while the first is still being recorded waits for it. The \
               Archivist holds a key as long as the resource it made.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "Xynolog-Principal";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The DID of the caller the gateway verified. The \
                           record attributes the resource to it. Believed \
                           because only one of the knowledge base's own \
                           services can call this route.";
                      schema = Author.schema ~type_:[ String ] ~min_length:1 ();
                    };
                  Inline
                    {
                      name = "Idempotency-Key";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The uploader's name for this upload, as the gateway \
                           received it: the same on every attempt at one \
                           upload.";
                      schema =
                        Author.schema ~type_:[ String ] ~min_length:1
                          ~max_length:255 ();
                    };
                ];
            request_body =
              Some
                {
                  required = true;
                  content =
                    [
                      ( "multipart/form-data",
                        {
                          schema =
                            Author.schema
                              ~ref_:
                                (Author.ref
                                   Definitions_schemas.Resource_upload.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "200",
                  Inline
                    {
                      description =
                        "The resource is recorded: by this upload, or by the \
                         first with its key.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas
                                         .Create_resource_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "`Xynolog-Principal` or `Idempotency-Key` is missing; \
                         the body is not multipart/form-data, or not a \
                         ResourceUpload; the base media type is not supported; \
                         `storageUri` names no place an upload may; \
                         `entityTypes`, `instrument` or `originatedFrom` is \
                         not what it must be; or `representationFields` is \
                         not, does not describe each `representation` part, or \
                         gives one a bad `instrument` or a place no file may \
                         be added at; or the upload names one of `jobId` and \
                         `attempt` without the other, a job and no resource it \
                         was made from, or a job that is not for it. The \
                         message names what is wrong. Nothing is stored or \
                         recorded.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The upload names an annotation it was made for, on a \
                         resource that the record does not hold. Nothing is \
                         stored or recorded.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ( "409",
                  Inline
                    {
                      description =
                        "The upload's `storageUri`, or a `representation` \
                         part's, is where another file is, where a resource \
                         holds one that is gone, or where another of this \
                         upload is to be. Nothing is stored or recorded.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ( "412",
                  Inline
                    {
                      description =
                        "The upload is for a job in an attempt that the caller \
                         does not hold, or that is over. Nothing is stored or \
                         recorded.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ( "422",
                  Inline
                    {
                      description =
                        "The `Idempotency-Key` names a resource its principal \
                         recorded, or the job has made its resource, from \
                         other fields or other bytes of the display. Nothing \
                         is stored or recorded.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ( "500",
                  Inline
                    {
                      description =
                        "A file could not be stored, or the record refused the \
                         resource or a further file; the message says why. A \
                         resource recorded without a further file gets it when \
                         the upload is sent again under its key, unless the \
                         file's place is taken by then.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
              ];
            limits = None;
          };
    }
