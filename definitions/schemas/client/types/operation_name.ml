open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "OperationName"
    (Author.schema ~title:"OperationName"
       ~description:
         "A request/reply operation of the bus, by its request channel: each \
          of definitions/tables/bus/registry.ml's operations, in its order. \
          Which an operation is decides what its request, its result and its \
          failure carry."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "bind:update-body";
           String_literal "browse:resource-requested";
           String_literal "browse:resources-requested";
           String_literal "browse:annotation-requested";
           String_literal "browse:annotation-history-requested";
           String_literal "browse:events-requested";
           String_literal "browse:entity-types-requested";
           String_literal "browse:tag-schemas-requested";
           String_literal "browse:engines-requested";
           String_literal "browse:profiles-requested";
           String_literal "browse:kb-requested";
           String_literal "browse:directory-requested";
           String_literal "browse:conversations-requested";
           String_literal "frame:add-entity-type";
           String_literal "frame:add-tag-schema";
           String_literal "gather:requested";
           String_literal "gather:resource-requested";
           String_literal "gather:summary-requested";
           String_literal "gather:referenced-by-requested";
           String_literal "gather:limits-requested";
           String_literal "job:create";
           String_literal "job:ask";
           String_literal "job:status-requested";
           String_literal "job:list-requested";
           String_literal "job:take";
           String_literal "job:claim";
           String_literal "job:settle";
           String_literal "job:cancel-requested";
           String_literal "job:register-workers";
           String_literal "job:workers-requested";
           String_literal "job:append";
           String_literal "conversation:start-run";
           String_literal "conversation:call-tools";
           String_literal "conversation:return-tool";
           String_literal "conversation:end-run";
           String_literal "mark:create-request";
           String_literal "mark:commit";
           String_literal "mark:delete";
           String_literal "mark:archive";
           String_literal "mark:unarchive";
           String_literal "mark:update-entity-types";
           String_literal "mark:name-conversation";
           String_literal "match:search-requested";
           String_literal "match:resources-requested";
           String_literal "match:limits-requested";
           String_literal "weave:rebuild";
           String_literal "yield:create";
           String_literal "yield:clone-persist";
           String_literal "yield:update";
           String_literal "yield:clone-create";
           String_literal "yield:clone-resource-requested";
           String_literal "yield:clone-token-requested";
           String_literal "yield:add-turn";
         ]
       ())
