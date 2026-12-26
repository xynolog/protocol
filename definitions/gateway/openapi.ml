open Xynolog_protocol_schema

let v =
  Author.document Gateway
    {
      info =
        {
          title = "Xynolog API";
          version = "0.1.0";
          description =
            "Semantic Knowledge Platform API\n\n\
             **How long a connection waits.** A connection must send its first \
             request's head whole within `x-xynolog-limits.requestHeadSeconds` \
             of opening. After each answer it is kept open \
             `idleConnectionSeconds` for the first byte of its next request, \
             longer than HTTP clients commonly keep an idle connection pooled, \
             so the gateway is not the side that closes a connection a client \
             may still reuse. Once a head has begun arriving, it must be whole \
             within `requestHeadSeconds` of its first byte. Past any of these, \
             the connection is closed with nothing written to it.";
          license =
            {
              name = "Apache-2.0";
              url = "https://www.apache.org/licenses/LICENSE-2.0";
            };
        };
      servers =
        [
          {
            url = "http://{host}:{port}";
            description =
              "A knowledge base's gateway, at the address its operator gives \
               it.";
            variables =
              [
                ("host", { default = "localhost" });
                ("port", { default = "4000" });
              ];
          };
        ];
      limits =
        [
          ("requestHeadSeconds", Count 30); ("idleConnectionSeconds", Count 120);
        ];
      paths =
        [
          ("/api/health", Author.file_ref Get_health.v);
          ("/", Author.file_ref Get_health_at_root.v);
          ("/api/openapi.json", Author.file_ref Get_open_api_document.v);
          ( "/.well-known/oauth-protected-resource",
            Author.file_ref Get_protected_resource_metadata.v );
          ("/api/tokens/media", Author.file_ref Create_media_token.v);
          ("/api/users/me", Author.file_ref Get_current_user.v);
          ("/api/status", Author.file_ref Get_status.v);
          ("/bus/subscribe", Author.file_ref Subscribe_to_bus.v);
          ("/bus/emit", Author.file_ref Emit_on_bus.v);
          ("/resources", Author.file_ref Upload_resource.v);
          ("/resources/{id}", Author.file_ref Get_resource_representation.v);
          ( "/resources/{id}/representations",
            Author.file_ref Upload_representation.v );
          ("/resources/{id}/jsonld", Author.file_ref Get_resource_json_ld.v);
          ( "/resources/{id}/annotations",
            Author.file_ref Get_resource_annotations.v );
          ( "/api/resources/{id}",
            Author.file_ref Get_resource_representation_with_media_token.v );
          ("/conversations/{conversationId}", Author.file_ref Get_conversation.v);
          ( "/conversations/{conversationId}/turns/{turnId}",
            Author.file_ref Upload_message.v );
          ( "/conversations/{conversationId}/runs/{runId}",
            Author.file_ref Get_conversation_run.v );
          ("/given-texts", Author.file_ref Upload_given_text.v);
        ];
      components =
        {
          security_schemes =
            [
              ( "bearerAuth",
                Http
                  {
                    scheme = "bearer";
                    bearer_format = "JWT";
                    description =
                      Some
                        "`Authorization: Bearer <JWT>` — the scheme name in \
                         any case (RFC 7235); a header naming another scheme, \
                         or none, carries no credential, and nor does a \
                         cookie.\n\n\
                         **The issuer's token.** People and agents alike sign \
                         in at the knowledge base's trusted issuer \
                         (`identity.issuer` in the gateway's configuration \
                         document), and the token it mints is their bearer \
                         here. Signed RS256 by a key the issuer publishes at \
                         the `jwks_uri` its \
                         `/.well-known/openid-configuration` names. The \
                         gateway fetches that key set when it holds none, when \
                         the one it holds is \
                         `x-xynolog-limits.keySetMaxAgeSeconds` old, and for a \
                         `kid` the set does not have once the set is \
                         `keyRefetchCooldownSeconds` old. A fetch is given \
                         `keyFetchDeadlineSeconds`, discovery included; one \
                         that fails is not tried again for \
                         `keyRefetchCooldownSeconds`, and requests that need \
                         the keys meanwhile share the one fetch or its \
                         failure. With no usable set, a token is refused. \
                         `iss` must equal the configured issuer exactly. `aud` \
                         must contain this knowledge base's resource \
                         identifier: its did:web resolved to an https URL, the \
                         value `/.well-known/oauth-protected-resource` \
                         publishes as `resource`. Expired, not-yet-valid or \
                         wrongly signed tokens are refused. The holder is \
                         named by the subject its issuer asserted, the value \
                         of the claim `identity.subjectClaim` selects, which \
                         must be a non-empty string, percent-encoded, under \
                         the knowledge base's `site.domain`: \
                         `did:web:<domain>:agents:<subject>` when the token's \
                         `kind` claim is `agent`, which the issuer stamps on \
                         every agent's account and no person's, and \
                         `did:web:<domain>:users:<subject>` otherwise. `email` \
                         is optional; when present, `email_verified: false` is \
                         refused. `name` and `picture` are displayed when \
                         present, and `name` is what the record calls the \
                         holder, a person or an agent: one whose token has \
                         never carried a name has none there. Capabilities \
                         ride a flat `roles` array: `xynolog-service` marks a \
                         service's account. \
                         definitions/tables/principals/roles.ml states the \
                         claims and the roles. A token whose claims do not \
                         make a `UserId` names no principal and is refused. \
                         Whatever route it reaches, the verified holder's DID \
                         is what `POST /bus/emit` stamps as `_userId`. How \
                         every name here is formed — the encoding exactly, \
                         with cases — is \
                         definitions/tables/principals/cases.ml.\n\n\
                         **Refused requests.** A request whose credential is \
                         refused is counted against the holder its token \
                         names, read without verifying it: the claim the \
                         gateway names a holder by, `identity.subjectClaim`, \
                         of a token naming the trusted issuer as its `iss`. A \
                         request with no token, or with one that names another \
                         issuer or no holder, is counted in one count shared \
                         by every such request. Each holder may have \
                         `x-xynolog-limits.refusalBurst` requests refused at \
                         once, and `refusalsPerSecond` after, per gateway \
                         process; past that, a refused request is answered 429 \
                         with the `LimitRefusal` code `refusal-rate` and a \
                         `Retry-After` in place of its 401. A token that \
                         verifies is never counted and never limited, whatever \
                         its holder's count, so naming another's holder in a \
                         forged token cannot lock them out; and the roles a \
                         refused token claims are not read. The gateway counts \
                         at most `refusalHolders` holders, and drops the one \
                         it began counting first to count another.";
                    limits =
                      Some
                        [
                          ("keySetMaxAgeSeconds", Count 600);
                          ("keyRefetchCooldownSeconds", Count 30);
                          ("keyFetchDeadlineSeconds", Count 5);
                          ("refusalsPerSecond", Count 10);
                          ("refusalBurst", Count 100);
                          ("refusalHolders", Count 1024);
                        ];
                  } );
              ( "mediaToken",
                Api_key
                  {
                    in_ = Query;
                    name = "token";
                    description =
                      "A media token from `POST /api/tokens/media`, as \
                       definitions/tables/gateway/media_token.ml states it: \
                       signed by the gateway's own key ring (`JWT_SECRET`), \
                       which signs nothing else, naming the knowledge base \
                       whose gateway minted it, one of its resources and one \
                       file of that, by its checksum. Accepted only by `GET \
                       /api/resources/{id}` of that knowledge base's gateway, \
                       and only for the file it names, which the read's \
                       `checksum` names too: a gateway sharing the ring but \
                       serving another knowledge base refuses it — for \
                       `<img>`, media players, PDF.js and download links, \
                       which are given an address and nothing else.";
                  } );
            ];
          parameters =
            Some
              [
                ("Traceparent", Author.file_ref Traceparent.v);
                ("Tracestate", Author.file_ref Tracestate.v);
              ];
          responses =
            Some
              [
                ("Unauthorized", Author.file_ref Unauthorized.v);
                ("InternalError", Author.file_ref Internal_error.v);
                ("ServiceUnavailable", Author.file_ref Service_unavailable.v);
                ("PayloadTooLarge", Author.file_ref Payload_too_large.v);
                ("RangeNotSatisfiable", Author.file_ref Range_not_satisfiable.v);
                ("TooManyRequests", Author.file_ref Too_many_requests.v);
                ("AtCapacity", Author.file_ref At_capacity.v);
              ];
          schemas =
            [
              ( "AddRepresentationResponse",
                Author.ref Definitions_schemas.Add_representation_response.v );
              ("Agent", Author.ref Definitions_schemas.Agent.v);
              ("AgentPerson", Author.ref Definitions_schemas.Agent_person.v);
              ("AgentSoftware", Author.ref Definitions_schemas.Agent_software.v);
              ( "OneOrMoreAgents",
                Author.ref Definitions_schemas.One_or_more_agents.v );
              ("Instrument", Author.ref Definitions_schemas.Instrument.v);
              ("Annotation", Author.ref Definitions_schemas.Annotation.v);
              ( "AnnotationAddedPayload",
                Author.ref Definitions_schemas.Annotation_added_payload.v );
              ( "AnnotationBodies",
                Author.ref Definitions_schemas.Annotation_bodies.v );
              ( "AnnotationBody",
                Author.ref Definitions_schemas.Annotation_body.v );
              ( "AnnotationBodyUpdatedPayload",
                Author.ref Definitions_schemas.Annotation_body_updated_payload.v
              );
              ("AnnotationId", Author.ref Definitions_schemas.Annotation_id.v);
              ( "AnnotationRemovedPayload",
                Author.ref Definitions_schemas.Annotation_removed_payload.v );
              ( "AnnotationSelector",
                Author.ref Definitions_schemas.Annotation_selector.v );
              ( "AnnotationTarget",
                Author.ref Definitions_schemas.Annotation_target.v );
              ( "AttributedEvent",
                Author.ref Definitions_schemas.Attributed_event.v );
              ( "BeckonFocusEvent",
                Author.ref Definitions_schemas.Beckon_focus_event.v );
              ( "BeckonHoverEvent",
                Author.ref Definitions_schemas.Beckon_hover_event.v );
              ( "BeckonSparkleEvent",
                Author.ref Definitions_schemas.Beckon_sparkle_event.v );
              ( "BindBodyOperation",
                Author.ref Definitions_schemas.Bind_body_operation.v );
              ( "BindBodyUpdated",
                Author.ref Definitions_schemas.Bind_body_updated.v );
              ( "BindInitiateCommand",
                Author.ref Definitions_schemas.Bind_initiate_command.v );
              ( "BindUpdateBodyCommand",
                Author.ref Definitions_schemas.Bind_update_body_command.v );
              ( "BodyOperationAdd",
                Author.ref Definitions_schemas.Body_operation_add.v );
              ( "BodyOperationRemove",
                Author.ref Definitions_schemas.Body_operation_remove.v );
              ( "BodyOperationReplace",
                Author.ref Definitions_schemas.Body_operation_replace.v );
              ("BodyOperation", Author.ref Definitions_schemas.Body_operation.v);
              ("BodyPurpose", Author.ref Definitions_schemas.Body_purpose.v);
              ( "BrowseEnginesRequest",
                Author.ref Definitions_schemas.Browse_engines_request.v );
              ( "BrowseEnginesResult",
                Author.ref Definitions_schemas.Browse_engines_result.v );
              ( "BrowseProfilesRequest",
                Author.ref Definitions_schemas.Browse_profiles_request.v );
              ( "BrowseProfilesResult",
                Author.ref Definitions_schemas.Browse_profiles_result.v );
              ( "BrowseAnnotationHistoryRequest",
                Author.ref
                  Definitions_schemas.Browse_annotation_history_request.v );
              ( "BrowseAnnotationHistoryResult",
                Author.ref
                  Definitions_schemas.Browse_annotation_history_result.v );
              ( "BrowseAnnotationRequest",
                Author.ref Definitions_schemas.Browse_annotation_request.v );
              ( "BrowseAnnotationResult",
                Author.ref Definitions_schemas.Browse_annotation_result.v );
              ("AnchorRect", Author.ref Definitions_schemas.Anchor_rect.v);
              ( "BrowseClickEvent",
                Author.ref Definitions_schemas.Browse_click_event.v );
              ( "BrowseDirectoryRequest",
                Author.ref Definitions_schemas.Browse_directory_request.v );
              ( "BrowseDirectoryResult",
                Author.ref Definitions_schemas.Browse_directory_result.v );
              ( "BrowseDirectoryResultResponse",
                Author.ref
                  Definitions_schemas.Browse_directory_result_response.v );
              ( "BrowseEntityTypeClickedEvent",
                Author.ref
                  Definitions_schemas.Browse_entity_type_clicked_event.v );
              ( "BrowseEntityTypesRequest",
                Author.ref Definitions_schemas.Browse_entity_types_request.v );
              ( "BrowseEntityTypesResult",
                Author.ref Definitions_schemas.Browse_entity_types_result.v );
              ( "BrowseEventsRequest",
                Author.ref Definitions_schemas.Browse_events_request.v );
              ( "BrowseEventsResult",
                Author.ref Definitions_schemas.Browse_events_result.v );
              ( "BrowseExternalNavigateEvent",
                Author.ref Definitions_schemas.Browse_external_navigate_event.v
              );
              ( "BrowseKbRequest",
                Author.ref Definitions_schemas.Browse_kb_request.v );
              ( "BrowseKbResult",
                Author.ref Definitions_schemas.Browse_kb_result.v );
              ( "BrowseLinkClickedEvent",
                Author.ref Definitions_schemas.Browse_link_clicked_event.v );
              ( "BrowsePanelOpenEvent",
                Author.ref Definitions_schemas.Browse_panel_open_event.v );
              ( "BrowsePanelToggleEvent",
                Author.ref Definitions_schemas.Browse_panel_toggle_event.v );
              ( "BrowseResourceOpenEvent",
                Author.ref Definitions_schemas.Browse_resource_open_event.v );
              ( "BrowseResourceViewedEvent",
                Author.ref Definitions_schemas.Browse_resource_viewed_event.v );
              ( "BrowseResourceCloseEvent",
                Author.ref Definitions_schemas.Browse_resource_close_event.v );
              ( "BrowseResourceReorderEvent",
                Author.ref Definitions_schemas.Browse_resource_reorder_event.v
              );
              ("AnchoredText", Author.ref Definitions_schemas.Anchored_text.v);
              ("JobId", Author.ref Definitions_schemas.Job_id.v);
              ("PdfTextItem", Author.ref Definitions_schemas.Pdf_text_item.v);
              ( "AnchoredTextAnswer",
                Author.ref Definitions_schemas.Anchored_text_answer.v );
              ( "AnchoredTextAbsent",
                Author.ref Definitions_schemas.Anchored_text_absent.v );
              ( "BrowseResourceRequest",
                Author.ref Definitions_schemas.Browse_resource_request.v );
              ( "BrowseResourceResult",
                Author.ref Definitions_schemas.Browse_resource_result.v );
              ( "BrowseResourcesRequest",
                Author.ref Definitions_schemas.Browse_resources_request.v );
              ( "BrowseResourcesResult",
                Author.ref Definitions_schemas.Browse_resources_result.v );
              ( "BrowseRouterPushEvent",
                Author.ref Definitions_schemas.Browse_router_push_event.v );
              ( "BrowseTagSchemasRequest",
                Author.ref Definitions_schemas.Browse_tag_schemas_request.v );
              ( "BrowseTagSchemasResult",
                Author.ref Definitions_schemas.Browse_tag_schemas_result.v );
              ( "BusEmitAccepted",
                Author.ref Definitions_schemas.Bus_emit_accepted.v );
              ( "BusEmitRequest",
                Author.ref Definitions_schemas.Bus_emit_request.v );
              ( "BusSubscribeRequest",
                Author.ref Definitions_schemas.Bus_subscribe_request.v );
              ( "CloneResourceWithTokenResponse",
                Author.ref
                  Definitions_schemas.Clone_resource_with_token_response.v );
              ("EngineEntry", Author.ref Definitions_schemas.Engine_entry.v);
              ("CommandError", Author.ref Definitions_schemas.Command_error.v);
              ("ContentFormat", Author.ref Definitions_schemas.Content_format.v);
              ( "ContextualSummaryResponse",
                Author.ref Definitions_schemas.Contextual_summary_response.v );
              ( "CreateAnnotationRequest",
                Author.ref Definitions_schemas.Create_annotation_request.v );
              ( "CreateResourceResponse",
                Author.ref Definitions_schemas.Create_resource_response.v );
              ("DirEntry", Author.ref Definitions_schemas.Dir_entry.v);
              ( "DirectoryEntry",
                Author.ref Definitions_schemas.Directory_entry.v );
              ("DiscoveredKB", Author.ref Definitions_schemas.Discovered_kb.v);
              ( "DiscoveryDocument",
                Author.ref Definitions_schemas.Discovery_document.v );
              ("KbPlacement", Author.ref Definitions_schemas.Kb_placement.v);
              ( "EnrichedResourceEvent",
                Author.ref Definitions_schemas.Enriched_resource_event.v );
              ( "EntityTagChangedPayload",
                Author.ref Definitions_schemas.Entity_tag_changed_payload.v );
              ( "EntityTypeAddedPayload",
                Author.ref Definitions_schemas.Entity_type_added_payload.v );
              ("ErrorResponse", Author.ref Definitions_schemas.Error_response.v);
              ("EventMetadata", Author.ref Definitions_schemas.Event_metadata.v);
              ("ExtractedText", Author.ref Definitions_schemas.Extracted_text.v);
              ("PdfClass", Author.ref Definitions_schemas.Pdf_class.v);
              ( "ExtractionMethod",
                Author.ref Definitions_schemas.Extraction_method.v );
              ("OcrConfidence", Author.ref Definitions_schemas.Ocr_confidence.v);
              ( "ExtractionDeclined",
                Author.ref Definitions_schemas.Extraction_declined.v );
              ( "ExtractionDeclinedReason",
                Author.ref Definitions_schemas.Extraction_declined_reason.v );
              ( "ExtractionOutcome",
                Author.ref Definitions_schemas.Extraction_outcome.v );
              ( "PageAnchoredText",
                Author.ref Definitions_schemas.Page_anchored_text.v );
              ( "PageAnchoredTextExtracted",
                Author.ref Definitions_schemas.Page_anchored_text_extracted.v );
              ( "PageAnchoredTextDeclined",
                Author.ref Definitions_schemas.Page_anchored_text_declined.v );
              ("FileEntry", Author.ref Definitions_schemas.File_entry.v);
              ( "FragmentSelector",
                Author.ref Definitions_schemas.Fragment_selector.v );
              ( "FrameAddEntityTypeCommand",
                Author.ref Definitions_schemas.Frame_add_entity_type_command.v
              );
              ("FrameAddOk", Author.ref Definitions_schemas.Frame_add_ok.v);
              ( "FrameAddOkResponse",
                Author.ref Definitions_schemas.Frame_add_ok_response.v );
              ( "FrameAddTagSchemaCommand",
                Author.ref Definitions_schemas.Frame_add_tag_schema_command.v );
              ( "GatherAnnotationComplete",
                Author.ref Definitions_schemas.Gather_annotation_complete.v );
              ( "GatherAnnotationOptions",
                Author.ref Definitions_schemas.Gather_annotation_options.v );
              ( "GatherAnnotationRequest",
                Author.ref Definitions_schemas.Gather_annotation_request.v );
              ( "GatherResourceComplete",
                Author.ref Definitions_schemas.Gather_resource_complete.v );
              ( "GatherResourceRequest",
                Author.ref Definitions_schemas.Gather_resource_request.v );
              ( "GatherResourceRequestOptions",
                Author.ref Definitions_schemas.Gather_resource_request_options.v
              );
              ( "GatherSummaryRequest",
                Author.ref Definitions_schemas.Gather_summary_request.v );
              ( "GatherReferencedByRequest",
                Author.ref Definitions_schemas.Gather_referenced_by_request.v );
              ( "GatherReferencedByResult",
                Author.ref Definitions_schemas.Gather_referenced_by_result.v );
              ("FailureClass", Author.ref Definitions_schemas.Failure_class.v);
              ( "GatheredContext",
                Author.ref Definitions_schemas.Gathered_context.v );
              ( "GenerationJobParams",
                Author.ref Definitions_schemas.Generation_job_params.v );
              ( "GetAnnotationHistoryResponse",
                Author.ref Definitions_schemas.Get_annotation_history_response.v
              );
              ( "GetAnnotationResponse",
                Author.ref Definitions_schemas.Get_annotation_response.v );
              ( "GetAnnotationsResponse",
                Author.ref Definitions_schemas.Get_annotations_response.v );
              ( "GetEntityTypesResponse",
                Author.ref Definitions_schemas.Get_entity_types_response.v );
              ( "GetEventsResponse",
                Author.ref Definitions_schemas.Get_events_response.v );
              ( "GetReferencedByResponse",
                Author.ref Definitions_schemas.Get_referenced_by_response.v );
              ( "GetResourceByTokenResponse",
                Author.ref Definitions_schemas.Get_resource_by_token_response.v
              );
              ( "GetResourceResponse",
                Author.ref Definitions_schemas.Get_resource_response.v );
              ( "GetTagSchemasResponse",
                Author.ref Definitions_schemas.Get_tag_schemas_response.v );
              ( "HealthResponse",
                Author.ref Definitions_schemas.Health_response.v );
              ( "InferenceLimits",
                Author.ref Definitions_schemas.Inference_limits.v );
              ( "InferenceLimitsRequest",
                Author.ref Definitions_schemas.Inference_limits_request.v );
              ( "InferenceLimitsResult",
                Author.ref Definitions_schemas.Inference_limits_result.v );
              ("EngineLimits", Author.ref Definitions_schemas.Engine_limits.v);
              ( "GraphAnnotationNode",
                Author.ref Definitions_schemas.Graph_annotation_node.v );
              ( "GraphResourceNode",
                Author.ref Definitions_schemas.Graph_resource_node.v );
              ( "GraphConnection",
                Author.ref Definitions_schemas.Graph_connection.v );
              ("GraphCiter", Author.ref Definitions_schemas.Graph_citer.v);
              ( "JobCancelRequest",
                Author.ref Definitions_schemas.Job_cancel_request.v );
              ( "JobCancelCommand",
                Author.ref Definitions_schemas.Job_cancel_command.v );
              ( "JobClaimCommand",
                Author.ref Definitions_schemas.Job_claim_command.v );
              ( "JobCompleteCommand",
                Author.ref Definitions_schemas.Job_complete_command.v );
              ( "JobCompletedPayload",
                Author.ref Definitions_schemas.Job_completed_payload.v );
              ( "JobCreateCommand",
                Author.ref Definitions_schemas.Job_create_command.v );
              ( "JobCreatedResult",
                Author.ref Definitions_schemas.Job_created_result.v );
              ( "JobCreatedResultResponse",
                Author.ref Definitions_schemas.Job_created_result_response.v );
              ( "JobFailCommand",
                Author.ref Definitions_schemas.Job_fail_command.v );
              ( "JobCheckpointCommand",
                Author.ref Definitions_schemas.Job_checkpoint_command.v );
              ("ResourceId", Author.ref Definitions_schemas.Resource_id.v);
              ("UnitCursor", Author.ref Definitions_schemas.Unit_cursor.v);
              ("JobDeclined", Author.ref Definitions_schemas.Job_declined.v);
              ( "JobFailedPayload",
                Author.ref Definitions_schemas.Job_failed_payload.v );
              ( "JobCancelledPayload",
                Author.ref Definitions_schemas.Job_cancelled_payload.v );
              ("YieldJobDone", Author.ref Definitions_schemas.Yield_job_done.v);
              ("JobProgress", Author.ref Definitions_schemas.Job_progress.v);
              ( "JobProgressMessage",
                Author.ref Definitions_schemas.Job_progress_message.v );
              ( "JobProgressAnalyzing",
                Author.ref Definitions_schemas.Job_progress_analyzing.v );
              ( "JobProgressAnalyzingTags",
                Author.ref Definitions_schemas.Job_progress_analyzing_tags.v );
              ( "JobProgressCompleteCreated",
                Author.ref Definitions_schemas.Job_progress_complete_created.v
              );
              ( "JobProgressCompleteGenerated",
                Author.ref Definitions_schemas.Job_progress_complete_generated.v
              );
              ( "JobProgressCreatingAnnotations",
                Author.ref
                  Definitions_schemas.Job_progress_creating_annotations.v );
              ( "JobProgressCreatingResource",
                Author.ref Definitions_schemas.Job_progress_creating_resource.v
              );
              ( "JobProgressCreatingTagAnnotations",
                Author.ref
                  Definitions_schemas.Job_progress_creating_tag_annotations.v );
              ( "JobProgressDetectingEntities",
                Author.ref Definitions_schemas.Job_progress_detecting_entities.v
              );
              ( "JobProgressGeneratingResource",
                Author.ref
                  Definitions_schemas.Job_progress_generating_resource.v );
              ( "JobProgressLoading",
                Author.ref Definitions_schemas.Job_progress_loading.v );
              ( "JobQueuedEvent",
                Author.ref Definitions_schemas.Job_queued_event.v );
              ("JobConclusion", Author.ref Definitions_schemas.Job_conclusion.v);
              ( "JobAnnouncement",
                Author.ref Definitions_schemas.Job_announcement.v );
              ( "CancelledJobConclusion",
                Author.ref Definitions_schemas.Cancelled_job_conclusion.v );
              ( "FailedJobConclusion",
                Author.ref Definitions_schemas.Failed_job_conclusion.v );
              ("MarkJobDone", Author.ref Definitions_schemas.Mark_job_done.v);
              ( "JobReportProgressCommand",
                Author.ref Definitions_schemas.Job_report_progress_command.v );
              ("JobResult", Author.ref Definitions_schemas.Job_result.v);
              ( "JobStartCommand",
                Author.ref Definitions_schemas.Job_start_command.v );
              ("JobAskCommand", Author.ref Definitions_schemas.Job_ask_command.v);
              ( "JobAssignCommand",
                Author.ref Definitions_schemas.Job_assign_command.v );
              ( "JobStartedPayload",
                Author.ref Definitions_schemas.Job_started_payload.v );
              ( "JobAssignedPayload",
                Author.ref Definitions_schemas.Job_assigned_payload.v );
              ("JobAttempt", Author.ref Definitions_schemas.Job_attempt.v);
              ( "JobCancelAcceptedPayload",
                Author.ref Definitions_schemas.Job_cancel_accepted_payload.v );
              ( "JobReleasedPayload",
                Author.ref Definitions_schemas.Job_released_payload.v );
              ("JobMade", Author.ref Definitions_schemas.Job_made.v);
              ( "CompletedJobSettleCommand",
                Author.ref Definitions_schemas.Completed_job_settle_command.v );
              ( "FailedJobSettleCommand",
                Author.ref Definitions_schemas.Failed_job_settle_command.v );
              ("JobClaimReply", Author.ref Definitions_schemas.Job_claim_reply.v);
              ( "JobDescription",
                Author.ref Definitions_schemas.Job_description.v );
              ("JobError", Author.ref Definitions_schemas.Job_error.v);
              ("JobHeld", Author.ref Definitions_schemas.Job_held.v);
              ( "JobLastAttempt",
                Author.ref Definitions_schemas.Job_last_attempt.v );
              ( "JobRegisterWorkersCommand",
                Author.ref Definitions_schemas.Job_register_workers_command.v );
              ( "JobRegisterWorkersResult",
                Author.ref Definitions_schemas.Job_register_workers_result.v );
              ("JobReply", Author.ref Definitions_schemas.Job_reply.v);
              ( "JobSettleCommand",
                Author.ref Definitions_schemas.Job_settle_command.v );
              ( "JobSettleResult",
                Author.ref Definitions_schemas.Job_settle_result.v );
              ( "JobStopRequested",
                Author.ref Definitions_schemas.Job_stop_requested.v );
              ( "JobTakeCommand",
                Author.ref Definitions_schemas.Job_take_command.v );
              ("JobTakeReply", Author.ref Definitions_schemas.Job_take_reply.v);
              ("JobTakeResult", Author.ref Definitions_schemas.Job_take_result.v);
              ("JobWorker", Author.ref Definitions_schemas.Job_worker.v);
              ("JobWorkerId", Author.ref Definitions_schemas.Job_worker_id.v);
              ( "JobWorkersOfAccount",
                Author.ref Definitions_schemas.Job_workers_of_account.v );
              ( "JobWorkersRecord",
                Author.ref Definitions_schemas.Job_workers_record.v );
              ( "JobWorkersRequest",
                Author.ref Definitions_schemas.Job_workers_request.v );
              ( "JobWorkersResult",
                Author.ref Definitions_schemas.Job_workers_result.v );
              ( "MarkJobDescription",
                Author.ref Definitions_schemas.Mark_job_description.v );
              ( "ReleasedJobSettleCommand",
                Author.ref Definitions_schemas.Released_job_settle_command.v );
              ( "YieldJobDescription",
                Author.ref Definitions_schemas.Yield_job_description.v );
              ( "AnnotationsMade",
                Author.ref Definitions_schemas.Annotations_made.v );
              ("ResourceMade", Author.ref Definitions_schemas.Resource_made.v);
              ( "AnchoredTextMade",
                Author.ref Definitions_schemas.Anchored_text_made.v );
              ( "JobAppendCommand",
                Author.ref Definitions_schemas.Job_append_command.v );
              ( "JobAppendEvent",
                Author.ref Definitions_schemas.Job_append_event.v );
              ( "AssignedJobAppend",
                Author.ref Definitions_schemas.Assigned_job_append.v );
              ( "CancelAcceptedJobAppend",
                Author.ref Definitions_schemas.Cancel_accepted_job_append.v );
              ( "ReleasedJobAppend",
                Author.ref Definitions_schemas.Released_job_append.v );
              ( "CompletedJobAppend",
                Author.ref Definitions_schemas.Completed_job_append.v );
              ( "FailedJobAppend",
                Author.ref Definitions_schemas.Failed_job_append.v );
              ( "CancelledJobAppend",
                Author.ref Definitions_schemas.Cancelled_job_append.v );
              ("JobAppendOk", Author.ref Definitions_schemas.Job_append_ok.v);
              ( "JobAppendOkResponse",
                Author.ref Definitions_schemas.Job_append_ok_response.v );
              ( "PrincipalProfileCommand",
                Author.ref Definitions_schemas.Principal_profile_command.v );
              ( "PrincipalProfiledPayload",
                Author.ref Definitions_schemas.Principal_profiled_payload.v );
              ( "JobListRequest",
                Author.ref Definitions_schemas.Job_list_request.v );
              ( "JobListResponse",
                Author.ref Definitions_schemas.Job_list_response.v );
              ("JobListResult", Author.ref Definitions_schemas.Job_list_result.v);
              ("JobPosition", Author.ref Definitions_schemas.Job_position.v);
              ( "JobStatusRequest",
                Author.ref Definitions_schemas.Job_status_request.v );
              ( "JobStatusResult",
                Author.ref Definitions_schemas.Job_status_result.v );
              ("JobType", Author.ref Definitions_schemas.Job_type.v);
              ("KbDescription", Author.ref Definitions_schemas.Kb_description.v);
              ("KbDid", Author.ref Definitions_schemas.Kb_did.v);
              ("HttpEndpoint", Author.ref Definitions_schemas.Http_endpoint.v);
              ("KbEndpoint", Author.ref Definitions_schemas.Kb_endpoint.v);
              ("KbRead", Author.ref Definitions_schemas.Kb_read.v);
              ("KbTarget", Author.ref Definitions_schemas.Kb_target.v);
              ("KnowledgeBase", Author.ref Definitions_schemas.Knowledge_base.v);
              ("LocalEndpoint", Author.ref Definitions_schemas.Local_endpoint.v);
              ( "NewKnowledgeBase",
                Author.ref Definitions_schemas.New_knowledge_base.v );
              ( "KnowledgeGraph",
                Author.ref Definitions_schemas.Knowledge_graph.v );
              ( "KnowledgeGraphViews",
                Author.ref Definitions_schemas.Knowledge_graph_views.v );
              ( "ListResourcesResponse",
                Author.ref Definitions_schemas.List_resources_response.v );
              ( "MarkArchiveCommand",
                Author.ref Definitions_schemas.Mark_archive_command.v );
              ("MarkCreateOk", Author.ref Definitions_schemas.Mark_create_ok.v);
              ( "MarkCreateOkResponse",
                Author.ref Definitions_schemas.Mark_create_ok_response.v );
              ( "MarkCommitCommand",
                Author.ref Definitions_schemas.Mark_commit_command.v );
              ("MarkCommitOk", Author.ref Definitions_schemas.Mark_commit_ok.v);
              ( "MarkCreateRequest",
                Author.ref Definitions_schemas.Mark_create_request.v );
              ( "MarkDeleteCommand",
                Author.ref Definitions_schemas.Mark_delete_command.v );
              ("MarkDeleteOk", Author.ref Definitions_schemas.Mark_delete_ok.v);
              ( "MarkRequestedEvent",
                Author.ref Definitions_schemas.Mark_requested_event.v );
              ( "MarkSubmitEvent",
                Author.ref Definitions_schemas.Mark_submit_event.v );
              ( "MarkUnarchiveCommand",
                Author.ref Definitions_schemas.Mark_unarchive_command.v );
              ( "MarkUpdateBodyCommand",
                Author.ref Definitions_schemas.Mark_update_body_command.v );
              ( "MarkUpdateEntityTypesCommand",
                Author.ref
                  Definitions_schemas.Mark_update_entity_types_command.v );
              ( "MatchSearchFailed",
                Author.ref Definitions_schemas.Match_search_failed.v );
              ( "MatchSearchRequest",
                Author.ref Definitions_schemas.Match_search_request.v );
              ( "MatchSearchResult",
                Author.ref Definitions_schemas.Match_search_result.v );
              ( "MatchResourcesRequest",
                Author.ref Definitions_schemas.Match_resources_request.v );
              ( "MatchResourcesResponse",
                Author.ref Definitions_schemas.Match_resources_response.v );
              ( "MatchResourcesResult",
                Author.ref Definitions_schemas.Match_resources_result.v );
              ( "MediaTokenRequest",
                Author.ref Definitions_schemas.Media_token_request.v );
              ( "MediaTokenResponse",
                Author.ref Definitions_schemas.Media_token_response.v );
              ("Motivation", Author.ref Definitions_schemas.Motivation.v);
              ("PrincipalDid", Author.ref Definitions_schemas.Principal_did.v);
              ( "ProtectedResourceMetadata",
                Author.ref Definitions_schemas.Protected_resource_metadata.v );
              ("Representation", Author.ref Definitions_schemas.Representation.v);
              ( "OneOrMoreStrings",
                Author.ref Definitions_schemas.One_or_more_strings.v );
              ( "OneOrMoreUris",
                Author.ref Definitions_schemas.One_or_more_uris.v );
              ( "AddedRepresentationRole",
                Author.ref Definitions_schemas.Added_representation_role.v );
              ( "RepresentationFields",
                Author.ref Definitions_schemas.Representation_fields.v );
              ( "AnchoredTextFields",
                Author.ref Definitions_schemas.Anchored_text_fields.v );
              ( "RepresentationUpload",
                Author.ref Definitions_schemas.Representation_upload.v );
              ( "RepresentationAddedPayload",
                Author.ref Definitions_schemas.Representation_added_payload.v );
              ( "RepresentationRemovedPayload",
                Author.ref Definitions_schemas.Representation_removed_payload.v
              );
              ( "ResourceArchivedPayload",
                Author.ref Definitions_schemas.Resource_archived_payload.v );
              ( "ResourceClonedPayload",
                Author.ref Definitions_schemas.Resource_cloned_payload.v );
              ( "ResourceCreatedPayload",
                Author.ref Definitions_schemas.Resource_created_payload.v );
              ( "ResourceDescriptor",
                Author.ref Definitions_schemas.Resource_descriptor.v );
              ( "ResourceOrigin",
                Author.ref Definitions_schemas.Resource_origin.v );
              ("OriginLearned", Author.ref Definitions_schemas.Origin_learned.v);
              ( "ResourceMovedPayload",
                Author.ref Definitions_schemas.Resource_moved_payload.v );
              ( "ResourceUnarchivedPayload",
                Author.ref Definitions_schemas.Resource_unarchived_payload.v );
              ( "ResourceUpdatedPayload",
                Author.ref Definitions_schemas.Resource_updated_payload.v );
              ( "ScoredResource",
                Author.ref Definitions_schemas.Scored_resource.v );
              ("SemanticMatch", Author.ref Definitions_schemas.Semantic_match.v);
              ( "SessionJoinedEvent",
                Author.ref Definitions_schemas.Session_joined_event.v );
              ( "SessionLeftEvent",
                Author.ref Definitions_schemas.Session_left_event.v );
              ( "SettingsHoverDelayChangedEvent",
                Author.ref
                  Definitions_schemas.Settings_hover_delay_changed_event.v );
              ( "SettingsLocaleChangedEvent",
                Author.ref Definitions_schemas.Settings_locale_changed_event.v
              );
              ( "SettingsThemeChangedEvent",
                Author.ref Definitions_schemas.Settings_theme_changed_event.v );
              ( "SpecificResource",
                Author.ref Definitions_schemas.Specific_resource.v );
              ( "StatusResponse",
                Author.ref Definitions_schemas.Status_response.v );
              ( "StoredEventResponse",
                Author.ref Definitions_schemas.Stored_event_response.v );
              ( "SupportedMediaType",
                Author.ref Definitions_schemas.Supported_media_type.v );
              ("Selector", Author.ref Definitions_schemas.Selector.v);
              ("SvgSelector", Author.ref Definitions_schemas.Svg_selector.v);
              ("TagCategory", Author.ref Definitions_schemas.Tag_category.v);
              ("TagSchema", Author.ref Definitions_schemas.Tag_schema.v);
              ( "TagSchemaAddedPayload",
                Author.ref Definitions_schemas.Tag_schema_added_payload.v );
              ( "TextPositionSelector",
                Author.ref Definitions_schemas.Text_position_selector.v );
              ( "TextQuoteSelector",
                Author.ref Definitions_schemas.Text_quote_selector.v );
              ("TextualBody", Author.ref Definitions_schemas.Textual_body.v);
              ( "UpdateAnnotationBodyRequest",
                Author.ref Definitions_schemas.Update_annotation_body_request.v
              );
              ("UserId", Author.ref Definitions_schemas.User_id.v);
              ("UserResponse", Author.ref Definitions_schemas.User_response.v);
              ( "WeaveRebuildCommand",
                Author.ref Definitions_schemas.Weave_rebuild_command.v );
              ( "YieldCloneCreateCommand",
                Author.ref Definitions_schemas.Yield_clone_create_command.v );
              ( "YieldCloneCreated",
                Author.ref Definitions_schemas.Yield_clone_created.v );
              ( "YieldCloneResourceRequest",
                Author.ref Definitions_schemas.Yield_clone_resource_request.v );
              ( "YieldCloneTokenRequest",
                Author.ref Definitions_schemas.Yield_clone_token_request.v );
              ( "YieldCreateCommand",
                Author.ref Definitions_schemas.Yield_create_command.v );
              ( "YieldClonePersistCommand",
                Author.ref Definitions_schemas.Yield_clone_persist_command.v );
              ("YieldCreateOk", Author.ref Definitions_schemas.Yield_create_ok.v);
              ( "YieldClonePersistOk",
                Author.ref Definitions_schemas.Yield_clone_persist_ok.v );
              ( "YieldUpdateCommand",
                Author.ref Definitions_schemas.Yield_update_command.v );
              ("YieldUpdateOk", Author.ref Definitions_schemas.Yield_update_ok.v);
              ( "YieldedResource",
                Author.ref Definitions_schemas.Yielded_resource.v );
              ( "BusEventMessage",
                Author.ref Definitions_schemas.Bus_event_message.v );
              ("BusFrame", Author.ref Definitions_schemas.Bus_frame.v);
              ( "BusPingMessage",
                Author.ref Definitions_schemas.Bus_ping_message.v );
              ("BusResumeGap", Author.ref Definitions_schemas.Bus_resume_gap.v);
              ( "BusStreamMessage",
                Author.ref Definitions_schemas.Bus_stream_message.v );
              ( "EphemeralEventId",
                Author.ref Definitions_schemas.Ephemeral_event_id.v );
              ( "PersistedEventId",
                Author.ref Definitions_schemas.Persisted_event_id.v );
              ("ReplyEventId", Author.ref Definitions_schemas.Reply_event_id.v);
              ("KbIdentity", Author.ref Definitions_schemas.Kb_identity.v);
              ("Binary", Author.ref Definitions_schemas.Binary.v);
              ( "ResourceUpload",
                Author.ref Definitions_schemas.Resource_upload.v );
              ("LimitRefusal", Author.ref Definitions_schemas.Limit_refusal.v);
              ("JobMetadata", Author.ref Definitions_schemas.Job_metadata.v);
              ("JobParams", Author.ref Definitions_schemas.Job_params.v);
              ("MarkJobParams", Author.ref Definitions_schemas.Mark_job_params.v);
              ( "HighlightingJobParams",
                Author.ref Definitions_schemas.Highlighting_job_params.v );
              ( "CommentingJobParams",
                Author.ref Definitions_schemas.Commenting_job_params.v );
              ( "AssessingJobParams",
                Author.ref Definitions_schemas.Assessing_job_params.v );
              ( "LinkingJobParams",
                Author.ref Definitions_schemas.Linking_job_params.v );
              ( "TaggingJobParams",
                Author.ref Definitions_schemas.Tagging_job_params.v );
              ( "GenerationJobRequest",
                Author.ref Definitions_schemas.Generation_job_request.v );
              ( "MarkJobCreateCommand",
                Author.ref Definitions_schemas.Mark_job_create_command.v );
              ("Yielded", Author.ref Definitions_schemas.Yielded.v);
              ( "DerivedTextMediaType",
                Author.ref Definitions_schemas.Derived_text_media_type.v );
              ( "AnchoredTextJobParams",
                Author.ref Definitions_schemas.Anchored_text_job_params.v );
              ( "YieldJobParams",
                Author.ref Definitions_schemas.Yield_job_params.v );
              ( "YieldJobRequest",
                Author.ref Definitions_schemas.Yield_job_request.v );
              ( "AnchoredTextJobDone",
                Author.ref Definitions_schemas.Anchored_text_job_done.v );
              ( "YieldJobCreateCommand",
                Author.ref Definitions_schemas.Yield_job_create_command.v );
              ( "MarkJobQueuedEvent",
                Author.ref Definitions_schemas.Mark_job_queued_event.v );
              ( "YieldJobQueuedEvent",
                Author.ref Definitions_schemas.Yield_job_queued_event.v );
              ("MarkJobResult", Author.ref Definitions_schemas.Mark_job_result.v);
              ( "YieldJobResult",
                Author.ref Definitions_schemas.Yield_job_result.v );
              ( "MarkJobCompleteCommand",
                Author.ref Definitions_schemas.Mark_job_complete_command.v );
              ( "YieldJobCompleteCommand",
                Author.ref Definitions_schemas.Yield_job_complete_command.v );
              ("JobFilter", Author.ref Definitions_schemas.Job_filter.v);
              ("MarkJobFilter", Author.ref Definitions_schemas.Mark_job_filter.v);
              ( "YieldJobFilter",
                Author.ref Definitions_schemas.Yield_job_filter.v );
              ("JobPending", Author.ref Definitions_schemas.Job_pending.v);
              ( "JobStoredProgress",
                Author.ref Definitions_schemas.Job_stored_progress.v );
              ( "JobStoredResult",
                Author.ref Definitions_schemas.Job_stored_result.v );
              ("JobRunning", Author.ref Definitions_schemas.Job_running.v);
              ("JobComplete", Author.ref Definitions_schemas.Job_complete.v);
              ("JobFailed", Author.ref Definitions_schemas.Job_failed.v);
              ("JobCancelled", Author.ref Definitions_schemas.Job_cancelled.v);
              ("Job", Author.ref Definitions_schemas.Job.v);
              ("JobRecord", Author.ref Definitions_schemas.Job_record.v);
              ("JobRule", Author.ref Definitions_schemas.Job_rule.v);
              ( "JobClaimedResult",
                Author.ref Definitions_schemas.Job_claimed_result.v );
              ("LogLevel", Author.ref Definitions_schemas.Log_level.v);
              ("LogFormat", Author.ref Definitions_schemas.Log_format.v);
              ("CursorsPath", Author.ref Definitions_schemas.Cursors_path.v);
              ( "ServiceIdentity",
                Author.ref Definitions_schemas.Service_identity.v );
              ( "ServiceAddress",
                Author.ref Definitions_schemas.Service_address.v );
              ( "ResourceAnnotations",
                Author.ref Definitions_schemas.Resource_annotations.v );
              ("ResourceView", Author.ref Definitions_schemas.Resource_view.v);
              ( "EntityTypesProjection",
                Author.ref Definitions_schemas.Entity_types_projection.v );
              ( "TagSchemasProjection",
                Author.ref Definitions_schemas.Tag_schemas_projection.v );
              ( "ProfilesProjection",
                Author.ref Definitions_schemas.Profiles_projection.v );
              ("Profile", Author.ref Definitions_schemas.Profile.v);
              ( "StorageUriEntry",
                Author.ref Definitions_schemas.Storage_uri_entry.v );
              ( "ArchivistEngines",
                Author.ref Definitions_schemas.Archivist_engines.v );
              ("Engine", Author.ref Definitions_schemas.Engine.v);
              ( "InferenceProvider",
                Author.ref Definitions_schemas.Inference_provider.v );
              ("GatherFailed", Author.ref Definitions_schemas.Gather_failed.v);
              ( "GatherResourceFailed",
                Author.ref Definitions_schemas.Gather_resource_failed.v );
              ( "BrowseDirectoryFailed",
                Author.ref Definitions_schemas.Browse_directory_failed.v );
              ( "MarkDelegateTimeoutEvent",
                Author.ref Definitions_schemas.Mark_delegate_timeout_event.v );
              ( "ResourceErrorEvent",
                Author.ref Definitions_schemas.Resource_error_event.v );
              ( "JobCancelResult",
                Author.ref Definitions_schemas.Job_cancel_result.v );
              ("WeaveApplied", Author.ref Definitions_schemas.Weave_applied.v);
              ("SmeltSettled", Author.ref Definitions_schemas.Smelt_settled.v);
              ( "AnnotationReference",
                Author.ref Definitions_schemas.Annotation_reference.v );
              ( "BrowseConversationsRequest",
                Author.ref Definitions_schemas.Browse_conversations_request.v );
              ( "BrowseConversationsResult",
                Author.ref Definitions_schemas.Browse_conversations_result.v );
              ("CallId", Author.ref Definitions_schemas.Call_id.v);
              ("Conversation", Author.ref Definitions_schemas.Conversation.v);
              ( "ConversationCallToolsCommand",
                Author.ref Definitions_schemas.Conversation_call_tools_command.v
              );
              ( "ConversationEndRunCommand",
                Author.ref Definitions_schemas.Conversation_end_run_command.v );
              ( "ConversationId",
                Author.ref Definitions_schemas.Conversation_id.v );
              ( "ConversationNamedPayload",
                Author.ref Definitions_schemas.Conversation_named_payload.v );
              ( "ConversationReference",
                Author.ref Definitions_schemas.Conversation_reference.v );
              ( "ConversationReturnToolCommand",
                Author.ref
                  Definitions_schemas.Conversation_return_tool_command.v );
              ( "ConversationRun",
                Author.ref Definitions_schemas.Conversation_run.v );
              ( "ConversationRunDetail",
                Author.ref Definitions_schemas.Conversation_run_detail.v );
              ( "ConversationRunState",
                Author.ref Definitions_schemas.Conversation_run_state.v );
              ( "ConversationStartRunCommand",
                Author.ref Definitions_schemas.Conversation_start_run_command.v
              );
              ( "ConversationSummary",
                Author.ref Definitions_schemas.Conversation_summary.v );
              ( "ConversationTurn",
                Author.ref Definitions_schemas.Conversation_turn.v );
              ("GivenTextKind", Author.ref Definitions_schemas.Given_text_kind.v);
              ( "GivenTextUpload",
                Author.ref Definitions_schemas.Given_text_upload.v );
              ( "IncomingReference",
                Author.ref Definitions_schemas.Incoming_reference.v );
              ( "ListConversationsResponse",
                Author.ref Definitions_schemas.List_conversations_response.v );
              ("MadeAs", Author.ref Definitions_schemas.Made_as.v);
              ( "MarkNameConversationCommand",
                Author.ref Definitions_schemas.Mark_name_conversation_command.v
              );
              ("MessageUpload", Author.ref Definitions_schemas.Message_upload.v);
              ( "ResourceAtChecksum",
                Author.ref Definitions_schemas.Resource_at_checksum.v );
              ("RunEnd", Author.ref Definitions_schemas.Run_end.v);
              ( "RunEndedPayload",
                Author.ref Definitions_schemas.Run_ended_payload.v );
              ("RunId", Author.ref Definitions_schemas.Run_id.v);
              ( "RunStartedPayload",
                Author.ref Definitions_schemas.Run_started_payload.v );
              ("ToolArgument", Author.ref Definitions_schemas.Tool_argument.v);
              ("ToolArguments", Author.ref Definitions_schemas.Tool_arguments.v);
              ("ToolCall", Author.ref Definitions_schemas.Tool_call.v);
              ("ToolCallMade", Author.ref Definitions_schemas.Tool_call_made.v);
              ( "ToolCallOutcome",
                Author.ref Definitions_schemas.Tool_call_outcome.v );
              ( "ToolCallResult",
                Author.ref Definitions_schemas.Tool_call_result.v );
              ("ToolCallsMade", Author.ref Definitions_schemas.Tool_calls_made.v);
              ( "ToolReturnedPayload",
                Author.ref Definitions_schemas.Tool_returned_payload.v );
              ( "ToolsCalledPayload",
                Author.ref Definitions_schemas.Tools_called_payload.v );
              ( "TurnAddedPayload",
                Author.ref Definitions_schemas.Turn_added_payload.v );
              ("TurnId", Author.ref Definitions_schemas.Turn_id.v);
              ( "YieldAddTurnCommand",
                Author.ref Definitions_schemas.Yield_add_turn_command.v );
            ];
        };
    }
