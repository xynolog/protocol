open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_conversation_file_cases

let v =
  Author.table "archivist" "conversation-file-cases" ~stamp
    {
      comment =
        "The resources the Archivist makes for conversations, whose ids no \
         sender chooses. A message's id is the first 32 hex digits of the \
         SHA-256 of its conversation's id and its turn's, as the compact JSON \
         array `[conversationId, turnId]`. A text given to a model has the \
         first 32 of its content's checksum, so that the same text is the same \
         resource; what it was made as decides its name and its media type. \
         Instructions are kept byte for byte. Tool definitions are kept as \
         canonical JSON: the members of every object in order of their names \
         by code point, arrays in their own order, no white space, and strings \
         and numbers as RFC 8785 writes them.";
      messages =
        [
          {
            why = "two UUIDs";
            conversation_id = "0b7c4a52-9d1e-4f63-8a57-2f1f0c6f7e3d";
            turn_id = "5f0e7a1c-3b2d-4c8e-9a6f-1d2e3c4b5a69";
            resource_id = "167a862cf334a87ab0f9742e837dfef8";
          };
          {
            why =
              "the same turn's id in another conversation is another message's";
            conversation_id = "c-2";
            turn_id = "5f0e7a1c-3b2d-4c8e-9a6f-1d2e3c4b5a69";
            resource_id = "62056faf6f51e2b26cebde1dcc2f0095";
          };
          {
            why = "short ids";
            conversation_id = "c1";
            turn_id = "t1";
            resource_id = "340c404c9a8bfa17651dd793cb413c93";
          };
          {
            why = "a capital in a turn's id makes it another turn's";
            conversation_id = "c1";
            turn_id = "T1";
            resource_id = "7eecaebb1c05da2aa816c766edcf66ad";
          };
          {
            why =
              "the two are kept apart: where one ends and the other begins \
               counts";
            conversation_id = "c1t";
            turn_id = "1";
            resource_id = "62a821a4aa366d3efc7c71cb4ec589a0";
          };
        ];
      given =
        [
          {
            why = "instructions are kept as they are sent, line ends and all";
            made_as = Instructions;
            sent = "Answer from the knowledge base alone.\n";
            kept = "Answer from the knowledge base alone.\n";
            name = "Instructions";
            format = "text/plain";
            content_checksum =
              "e5fcf3844bd782f7e32baa93c58d7e44fe2569dfaa0448907b57b4855442ac77";
            resource_id = "e5fcf3844bd782f7e32baa93c58d7e44";
          };
          {
            why = "nor is what surrounds them trimmed";
            made_as = Instructions;
            sent = "  Answer from the knowledge base alone.\n\n";
            kept = "  Answer from the knowledge base alone.\n\n";
            name = "Instructions";
            format = "text/plain";
            content_checksum =
              "14d39f8d468ed0c22e590fe35b7c03174342c038062e6aab685bcac5194081a2";
            resource_id = "14d39f8d468ed0c22e590fe35b7c0317";
          };
          {
            why = "tool definitions are kept as canonical JSON";
            made_as = Tool_definitions;
            sent =
              "[\n\
              \  { \"name\": \"browse_resource\", \"description\": \"Read a \
               résumé\",\n\
              \    \"parameters\": { \"type\": \"object\", \"required\": \
               [\"id\"], \"properties\": { \"limit\": { \"minimum\": 1.0, \
               \"type\": \"integer\" }, \"id\": { \"type\": \"string\" } } } }\n\
               ]\n";
            kept =
              "[{\"description\":\"Read a \
               résumé\",\"name\":\"browse_resource\",\"parameters\":{\"properties\":{\"id\":{\"type\":\"string\"},\"limit\":{\"minimum\":1,\"type\":\"integer\"}},\"required\":[\"id\"],\"type\":\"object\"}}]";
            name = "Tool definitions";
            format = "application/json";
            content_checksum =
              "a942a33915ecb850b9b1b8d6e18e0b8d65072e95b04b6403281d4e6e12f615a3";
            resource_id = "a942a33915ecb850b9b1b8d6e18e0b8d";
          };
          {
            why = "so the same tools, spelled another way, are the same text";
            made_as = Tool_definitions;
            sent =
              "[{\"parameters\":{\"type\":\"object\",\"properties\":{\"id\":{\"type\":\"string\"},\"limit\":{\"type\":\"integer\",\"minimum\":1}},\"required\":[\"id\"]},\"name\":\"browse_resource\",\"description\":\"Read \
               a r\\u00e9sum\\u00e9\"}]";
            kept =
              "[{\"description\":\"Read a \
               résumé\",\"name\":\"browse_resource\",\"parameters\":{\"properties\":{\"id\":{\"type\":\"string\"},\"limit\":{\"minimum\":1,\"type\":\"integer\"}},\"required\":[\"id\"],\"type\":\"object\"}}]";
            name = "Tool definitions";
            format = "application/json";
            content_checksum =
              "a942a33915ecb850b9b1b8d6e18e0b8d65072e95b04b6403281d4e6e12f615a3";
            resource_id = "a942a33915ecb850b9b1b8d6e18e0b8d";
          };
          {
            why = "no tools at all are a list of none";
            made_as = Tool_definitions;
            sent = " [ ] ";
            kept = "[]";
            name = "Tool definitions";
            format = "application/json";
            content_checksum =
              "4f53cda18c2baa0c0354bb5f9a3ecbe5ed12ab4d8e11ba873c2f11161202b945";
            resource_id = "4f53cda18c2baa0c0354bb5f9a3ecbe5";
          };
        ];
    }
