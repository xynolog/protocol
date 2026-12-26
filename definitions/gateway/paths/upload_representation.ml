open Xynolog_protocol_schema

let answers description schema :
    Xynolog_protocol_schema.Openapi.(response or_ref) =
  Inline
    {
      description;
      headers = None;
      content =
        Some
          [ ("application/json", { schema = Author.schema ~ref_:schema () }) ];
    }

let refuses description =
  answers description (Author.ref Definitions_schemas.Error_response.v)

let v =
  Author.path_item Gateway "upload-representation"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "uploadRepresentation";
            summary = "Add a representation to a resource";
            description =
              "Upload one more file of a resource, beside its display, as \
               multipart/form-data: the drawing a picture was made from, the \
               Markdown behind a PDF. The gateway forwards the upload \
               untouched to the Archivist, which stores the bytes and records \
               the representation for the caller the gateway verified. Anyone \
               who may upload a resource may add to one. The representation \
               comes back with 202, as the resource now holds it. What follows \
               from it settles afterwards, announced by \
               `yield:representation-added` on the bus.\n\n\
               A resource's display is the file it was created with, so an \
               added file's `rel` is never `display`.\n\n\
               **An anchored text** (`rel` `anchored-text`) is the display's \
               text with the place of each word, where the display's media \
               type is one whose text is derived. Its upload states \
               AnchoredTextFields. It names no place, since the Archivist \
               chooses it, and says what bytes it was read from. Those have at \
               most one: a newer one takes the place of the one its `replaces` \
               names. One made for a job names it, as `jobId`, and the \
               `attempt` of it that the caller holds. The resource shows the \
               one of its display's present bytes. One read from bytes the \
               display had before is kept as theirs, and answered so, and the \
               resource shows it if they come back.\n\n\
               **A repeat.** A resource holds the same bytes once. An upload \
               of bytes the resource holds stores and records nothing, and is \
               answered with the representation that holds them, so an upload \
               may be sent again without being recorded twice. An anchored \
               text is a repeat where the one of its content has the same \
               bytes and was stated the same, by the same caller.\n\n\
               Bytes travel on this HTTP request, never on the bus.";
            tags = Some [ "Resources" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "id";
                      in_ = Path;
                      required = true;
                      description = None;
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Resource_id.v)
                          ();
                    };
                  Inline
                    {
                      name = "Idempotency-Key";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The uploader's own name for this upload, as for \
                           `POST /resources`: a new one for each upload, and \
                           the same on every attempt at it. A repeat is told \
                           by its bytes (above), not by its key.";
                      schema =
                        Author.schema ~type_:[ String ] ~min_length:1
                          ~max_length:255 ();
                    };
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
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
                                   Definitions_schemas.Representation_upload.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "202",
                  answers
                    "The resource holds the file: added by this upload, or \
                     held before it."
                    (Author.ref
                       Definitions_schemas.Add_representation_response.v) );
                ( "400",
                  refuses
                    "The upload is not multipart/form-data, or not a \
                     RepresentationUpload (a field it requires is missing, or \
                     one is not what it must be, `rel` `display` among them); \
                     `instrument` is not what it must be; the format's base \
                     media type is not a SupportedMediaType; `storageUri` \
                     names no place a file may be added at; an anchored text \
                     does not unpack, names a `storageUri`, is for a display \
                     whose text is not derived, was read from bytes the \
                     display never had, names one of `jobId` and `attempt` \
                     without the other, or names a job that is not for the \
                     text of this resource; or the upload carries no \
                     `Idempotency-Key`, or one that is not 1 to 255 \
                     characters. The message names what is wrong." );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  refuses
                    "`Resource not found`: the knowledge base has no such \
                     resource, or the path's `{id}` is not a `ResourceId` and \
                     so names none." );
                ( "409",
                  refuses
                    "Another file is at `storageUri`, of this resource, of \
                     another or of none, or a resource holds one there that is \
                     gone. An addition replaces no file. Or the bytes an \
                     anchored text was read from have another than the one it \
                     `replaces`. Nothing is stored or recorded. Final." );
                ( "412",
                  refuses
                    "The anchored text is for a job in an attempt that the \
                     caller does not hold, or that is over. Nothing is stored \
                     or recorded. Final." );
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ( "500",
                  refuses
                    "The knowledge base could not store or record the \
                     representation; the message says why." );
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
    }
