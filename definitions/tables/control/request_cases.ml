open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Control_request_cases

let v =
  Author.table "control" "request-cases" ~stamp
    {
      comment =
        "How a launcher answers a request line before any operation runs: each \
         case is one line a client sends to xynolog control, and the answer it \
         gets — none, for a notification; an error, with its JSON-RPC code and \
         the control code its data names; or a result, which holds to the \
         method's result schema. The launcher's codec runs every case \
         (control_cases_test.go). Desktop's client runs each request it would \
         send through its own validation of params, and refuses exactly those \
         the launcher refuses for their params: the cases answered with \
         control.invalid-params or control.unsupported-api-version \
         (control-cases.test.ts). `fields`: the JSON pointers the error's data \
         names, in any order.";
      cases =
        [
          {
            name = "launcher.about is answered with what the launcher is";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
            answer = Some (Result { id = `Int 1 });
          };
          {
            name = "a string id is answered under the same string";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":\"about-1\",\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
            answer = Some (Result { id = `String "about-1" });
          };
          {
            name =
              "a line that is not JSON is a parse error, answered under a null \
               id";
            line = "{\"jsonrpc\":\"2.0\",\"id\":1,";
            answer =
              Some (Error { id = None; error = { code = -32700; data = None } });
          };
          {
            name = "two JSON values on one line are a parse error";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}} \
               {}";
            answer =
              Some (Error { id = None; error = { code = -32700; data = None } });
          };
          {
            name = "a batch is refused: each request goes on a line of its own";
            line =
              "[{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}]";
            answer =
              Some (Error { id = None; error = { code = -32600; data = None } });
          };
          {
            name = "a request that does not state jsonrpc 2.0 is invalid";
            line =
              "{\"id\":1,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
            answer =
              Some (Error { id = None; error = { code = -32600; data = None } });
          };
          {
            name = "a member JSON-RPC does not define makes the request invalid";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"},\"trace\":true}";
            answer =
              Some (Error { id = None; error = { code = -32600; data = None } });
          };
          {
            name = "an id that is a fraction names no request";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":1.5,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
            answer =
              Some (Error { id = None; error = { code = -32600; data = None } });
          };
          {
            name = "a method the API has none of is not found";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"stack.restart\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 2);
                     error = { code = -32601; data = None };
                   });
          };
          {
            name =
              "a request with no params is refused: every request states its \
               apiVersion";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"launcher.about\"}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 3);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "params that are an array are refused";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"launcher.about\",\"params\":[\"control.xynolog.org/v1alpha1\"]}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 4);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "params that do not state apiVersion are refused, naming it";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"roots.list\",\"params\":{}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 5);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/apiVersion" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name =
              "a version this launcher does not speak is refused, naming the \
               ones it does";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":6,\"method\":\"roots.list\",\"params\":{\"apiVersion\":\"control.xynolog.org/v2\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 6);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.unsupported-api-version";
                               retryable = false;
                               fields = None;
                               supported =
                                 Some [ "control.xynolog.org/v1alpha1" ];
                             };
                       };
                   });
          };
          {
            name = "roots.init requires a destination directory";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":15,\"method\":\"roots.init\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"domain\":\"owner.github.io:repo\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 15);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/path" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name =
              "a member a method's params do not take is refused, naming it";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":7,\"method\":\"status.snapshot\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"verbose\":true}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 7);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/verbose" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a runtime the launcher does not drive is refused";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":8,\"method\":\"stack.start\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"runtime\":\"codespace\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 8);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/runtime" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "runtimes.status is answered with each runtime it drives";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":26,\"method\":\"runtimes.status\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
            answer = Some (Result { id = `Int 26 });
          };
          {
            name = "runtime.start names the runtime it starts";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":27,\"method\":\"runtime.start\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 27);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/runtime" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "runtime.start refuses a runtime the launcher does not drive";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":28,\"method\":\"runtime.start\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"runtime\":\"lxc\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 28);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/runtime" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a codespace target names its repository";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":9,\"method\":\"stack.stop\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"codespace\"}}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 9);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/target" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a local target names no repository";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":10,\"method\":\"auth.login\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"repo\":\"o/n\"}}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 10);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/target" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name =
              "useradd accepts a generated password for one explicit local root";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":16,\"method\":\"identity.useradd\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"root\":\"/kb\"},\"email\":\"person@example.com\",\"generatePassword\":true}}";
            answer = Some (Result { id = `Int 16 });
          };
          {
            name = "identity users list requires an explicit local root";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":19,\"method\":\"identity.users.list\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"root\":\"/kb\"}}}";
            answer = Some (Result { id = `Int 19 });
          };
          {
            name = "identity users list refuses to guess a local root";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":20,\"method\":\"identity.users.list\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\"}}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 20);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/target/root" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name =
              "useradd accepts a supplied password only when generation is off";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":18,\"method\":\"identity.useradd\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"root\":\"/kb\"},\"email\":\"person@example.com\",\"password\":\"case-table-password\",\"generatePassword\":false}}";
            answer = Some (Result { id = `Int 18 });
          };
          {
            name = "useradd requires the local root explicitly";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":17,\"method\":\"identity.useradd\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\"},\"email\":\"person@example.com\",\"generatePassword\":true}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 17);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/target/root" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a setting is set to a value: an empty one is refused";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":11,\"method\":\"settings.set\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"name\":\"runtime\",\"value\":\"\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 11);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/value" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "settings.path names one of the machine documents";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":12,\"method\":\"settings.path\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"document\":\"runtime\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 12);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/document" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a member of the wrong type is refused once, naming it";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":13,\"method\":\"stack.start\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"dryRun\":\"yes\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 13);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/dryRun" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a group the launcher has none of is refused";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":14,\"method\":\"stack.stop\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"group\":\"everything\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 14);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/group" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a run names one of the knowledge base's own services";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":21,\"method\":\"service.run\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"root\":\"/kb\"},\"service\":\"neo4j\",\"instance\":\"dispatcher-2\",\"environment\":{},\"mounts\":[],\"pathFirst\":[],\"ports\":[24105]}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 21);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/service" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a run's instance is named in lower case, with hyphens";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":22,\"method\":\"service.run\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"root\":\"/kb\"},\"service\":\"dispatcher\",\"instance\":\"Dispatcher \
               2\",\"environment\":{},\"mounts\":[],\"pathFirst\":[],\"ports\":[24105]}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 22);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/instance" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name =
              "a run states its environment, mounts, PATH's front and ports, \
               empty when it has none";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":23,\"method\":\"service.run\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"root\":\"/kb\"},\"service\":\"dispatcher\",\"instance\":\"dispatcher-2\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 23);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields =
                                 Some
                                   [
                                     "/environment";
                                     "/mounts";
                                     "/pathFirst";
                                     "/ports";
                                   ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a run names its local root explicitly";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":24,\"method\":\"service.run\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\"},\"service\":\"dispatcher\",\"instance\":\"dispatcher-2\",\"environment\":{},\"mounts\":[],\"pathFirst\":[],\"ports\":[24105]}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 24);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/target/root" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a signal is term or kill";
            line =
              "{\"jsonrpc\":\"2.0\",\"id\":25,\"method\":\"service.signal\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\",\"target\":{\"kind\":\"local\",\"root\":\"/kb\"},\"instance\":\"dispatcher-2\",\"signal\":\"hup\"}}";
            answer =
              Some
                (Error
                   {
                     id = Some (`Int 25);
                     error =
                       {
                         code = -32602;
                         data =
                           Some
                             {
                               code = "control.invalid-params";
                               retryable = false;
                               fields = Some [ "/signal" ];
                               supported = None;
                             };
                       };
                   });
          };
          {
            name = "a cancellation is a notification: it is never answered";
            line =
              "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/cancelled\",\"params\":{\"requestId\":99}}";
            answer = None;
          };
          {
            name =
              "a notification the client does not send in this API is ignored, \
               and never answered";
            line =
              "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/progress\",\"params\":{\"requestId\":1,\"kind\":\"log\",\"text\":\"hello\"}}";
            answer = None;
          };
        ];
    }
