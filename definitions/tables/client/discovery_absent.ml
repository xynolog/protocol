open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_discovery_absent

let v =
  Author.table "client" "discovery-absent" ~stamp
    {
      comment =
        "Why a client that read a launcher's discovery document \
         (definitions/schemas/discovery/discovery_document.ml) found no \
         launcher: each reason as every SDK spells it, and what it means. A \
         reader shows an absent launcher by its reason, and an absent launcher \
         is not one that manages nothing, so a reason means one thing in every \
         language.";
      reasons =
        [
          {
            reason = Not_found;
            docs =
              "There is no document where it was looked for: no file, an HTTP \
               status that is not success, or a page that is not JSON.";
          };
          {
            reason = Not_json;
            docs = "There is a document, and it is not JSON.";
          };
          {
            reason = Invalid;
            docs =
              "It is JSON, and not a discovery document: one entry that is not \
               what the schema says makes the whole document invalid, since a \
               partial reading would hide a running knowledge base without a \
               trace.";
          };
          {
            reason = Unsupported_version;
            docs =
              "It is a discovery document of a version this client does not \
               speak, and is not read in part.";
          };
          {
            reason = Unreadable;
            docs =
              "It could not be read at all: the file could not be opened or \
               decoded, or the request got no answer by its deadline.";
          };
        ];
    }
