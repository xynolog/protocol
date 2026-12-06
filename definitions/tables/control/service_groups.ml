open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Control_service_groups

let v =
  Author.table "control" "service-groups" ~stamp
    {
      comment =
        "AUTHORITY for the group each service role is in (ServiceRole, \
         ServiceGroup): what xynolog status shows together, and what --group \
         starts or stops. Each group once, in ServiceGroup's order, and each \
         role in exactly one group, in the order status reads them; read in \
         order, the roles are ServiceRole's. A knowledge base is its record \
         and its index. The issuer signs every knowledge base's accounts in. \
         The knowledge workers are where people and agents work on it. The \
         providers serve its models, and the telemetry watches them all.";
      groups =
        [
          {
            group = Record;
            roles = [ Gateway; Archivist; Dispatcher; Messaging ];
          };
          {
            group = Index;
            roles = [ Librarian; Smelter; Weaver; Graph; Vectors ];
          };
          { group = Issuer; roles = [ Identity; Identity_store ] };
          { group = Knowledge_workers; roles = [ Browser; Worker ] };
          { group = Providers; roles = [ Inference; Embedding ] };
          { group = Telemetry; roles = [ Collector; Traces; Metrics ] };
        ];
    }
